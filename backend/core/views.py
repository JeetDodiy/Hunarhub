from django.db.models import Avg, Q
from django.shortcuts import get_object_or_404
from rest_framework import generics, status
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from .models import Category, Quote, Review, ServiceRequest, User, WorkerProfile
from .serializers import (
    CategorySerializer,
    QuoteSerializer,
    RegisterSerializer,
    ReviewSerializer,
    ServiceRequestSerializer,
    UserSerializer,
    WorkerProfileSerializer,
)


class RegisterView(APIView):
    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response(
            {
                'access': str(refresh.access_token),
                'refresh': str(refresh),
                'user': UserSerializer(user).data,
            },
            status=status.HTTP_201_CREATED,
        )


class LoginView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        identifier = request.data.get('username') or request.data.get('phone')
        password = request.data.get('password')
        user = User.objects.filter(Q(username=identifier) | Q(phone=identifier)).first()

        if user and user.check_password(password):
            refresh = RefreshToken.for_user(user)
            data = {
                'access': str(refresh.access_token),
                'refresh': str(refresh),
                'user': UserSerializer(user).data,
            }
            if user.role == 'worker' and hasattr(user, 'worker_profile'):
                data['worker_profile'] = WorkerProfileSerializer(user.worker_profile).data
            return Response(data)

        return Response({'detail': 'Invalid username/phone or password'}, status=status.HTTP_401_UNAUTHORIZED)


class CategoryListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    queryset = Category.objects.filter(is_active=True)
    serializer_class = CategorySerializer


class WorkerListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    serializer_class = WorkerProfileSerializer

    def get_queryset(self):
        queryset = WorkerProfile.objects.select_related('user', 'category').filter(is_verified=True)
        city = self.request.query_params.get('city')
        category = self.request.query_params.get('category')
        search = self.request.query_params.get('search')

        if city:
            queryset = queryset.filter(user__city__iexact=city)
        if category and category.lower() != 'all':
            queryset = queryset.filter(category__name__iexact=category)
        if search:
            queryset = queryset.filter(
                Q(user__first_name__icontains=search)
                | Q(user__last_name__icontains=search)
                | Q(category__name__icontains=search)
                | Q(bio__icontains=search)
            )
        return queryset.order_by('-average_rating', '-experience_years')


class WorkerDetailView(generics.RetrieveAPIView):
    permission_classes = [AllowAny]
    queryset = WorkerProfile.objects.select_related('user', 'category')
    serializer_class = WorkerProfileSerializer

    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        worker_data = self.get_serializer(instance).data
        reviews = Review.objects.filter(request__worker=instance).order_by('-created_at')
        worker_data['reviews'] = ReviewSerializer(reviews, many=True).data
        return Response(worker_data)


class WorkerMeView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        profile = get_object_or_404(WorkerProfile, user=request.user)
        return Response(WorkerProfileSerializer(profile).data)

    def patch(self, request):
        profile = get_object_or_404(WorkerProfile, user=request.user)
        serializer = WorkerProfileSerializer(profile, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)


class ServiceRequestListCreateView(generics.ListCreateAPIView):
    permission_classes = [IsAuthenticated]
    serializer_class = ServiceRequestSerializer
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'worker' and hasattr(user, 'worker_profile'):
            return ServiceRequest.objects.filter(worker=user.worker_profile).order_by('-created_at')
        return ServiceRequest.objects.filter(customer=user).order_by('-created_at')

    def perform_create(self, serializer):
        address = serializer.validated_data.get('service_address') or self.request.user.address
        serializer.save(customer=self.request.user, service_address=address)


class SubmitQuoteView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        service_request = get_object_or_404(ServiceRequest, pk=pk, worker__user=request.user)
        quote, _ = Quote.objects.update_or_create(
            request=service_request,
            defaults={
                'estimated_cost': request.data.get('estimated_cost'),
                'worker_notes': request.data.get('worker_notes', ''),
                'is_accepted': False,
            },
        )
        service_request.status = 'quoted'
        service_request.save()
        return Response(QuoteSerializer(quote).data, status=status.HTTP_201_CREATED)


class AcceptQuoteView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request, pk):
        quote = get_object_or_404(Quote, pk=pk, request__customer=request.user)
        quote.is_accepted = True
        quote.save()

        service_request = quote.request
        service_request.status = 'accepted'
        service_request.save()
        return Response(ServiceRequestSerializer(service_request).data)


class CompleteRequestView(APIView):
    permission_classes = [IsAuthenticated]

    def patch(self, request, pk):
        service_request = get_object_or_404(
            ServiceRequest,
            Q(customer=request.user) | Q(worker__user=request.user),
            pk=pk,
        )
        service_request.status = 'completed'
        service_request.save()
        return Response(ServiceRequestSerializer(service_request).data)


class SubmitReviewView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        service_request = get_object_or_404(ServiceRequest, pk=pk, customer=request.user)
        serializer = ReviewSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        review = serializer.save(request=service_request)

        # Recalculate worker's average rating
        worker = service_request.worker
        avg_rating = Review.objects.filter(request__worker=worker).aggregate(Avg('rating'))['rating__avg'] or 0
        worker.average_rating = round(avg_rating, 2)
        worker.save()

        return Response(ReviewSerializer(review).data, status=status.HTTP_201_CREATED)