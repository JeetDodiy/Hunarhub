from rest_framework import serializers
from .models import Category, Quote, Review, ServiceRequest, User, WorkerProfile


class UserSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ['id', 'username', 'full_name', 'first_name', 'last_name', 'email', 'phone', 'role', 'city', 'address']

    def get_full_name(self, obj):
        return obj.get_full_name() or obj.username


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=4)
    # Optional fields when registering as a Worker
    category = serializers.PrimaryKeyRelatedField(queryset=Category.objects.all(), required=False, allow_null=True)
    experience_years = serializers.IntegerField(required=False, default=0)
    skill_level = serializers.ChoiceField(choices=WorkerProfile.SKILL_LEVELS, required=False, default='beginner')
    bio = serializers.CharField(required=False, allow_blank=True, default='')
    id_proof = serializers.ImageField(required=False, allow_null=True)

    class Meta:
        model = User
        fields = [
            'username', 'password', 'first_name', 'last_name', 'email',
            'phone', 'role', 'city', 'address',
            'category', 'experience_years', 'skill_level', 'bio', 'id_proof'
        ]

    def create(self, validated_data):
        category = validated_data.pop('category', None)
        experience_years = validated_data.pop('experience_years', 0)
        skill_level = validated_data.pop('skill_level', 'beginner')
        bio = validated_data.pop('bio', '')
        id_proof = validated_data.pop('id_proof', None)
        password = validated_data.pop('password')

        user = User(**validated_data)
        user.set_password(password)
        user.save()

        if user.role == 'worker':
            WorkerProfile.objects.create(
                user=user,
                category=category,
                experience_years=experience_years,
                skill_level=skill_level,
                bio=bio,
                id_proof=id_proof,
            )
        return user


class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = ['id', 'name', 'icon', 'is_active']


class WorkerProfileSerializer(serializers.ModelSerializer):
    user = UserSerializer(read_only=True)
    category_name = serializers.CharField(source='category.name', read_only=True)
    completed_jobs = serializers.SerializerMethodField()

    class Meta:
        model = WorkerProfile
        fields = [
            'id', 'user', 'category', 'category_name', 'experience_years',
            'skill_level', 'bio', 'id_proof', 'is_verified', 'is_available',
            'average_rating', 'completed_jobs'
        ]

    def get_completed_jobs(self, obj):
        return obj.worker_requests.filter(status='completed').count()


class QuoteSerializer(serializers.ModelSerializer):
    class Meta:
        model = Quote
        fields = ['id', 'request', 'estimated_cost', 'worker_notes', 'is_accepted', 'created_at']
        read_only_fields = ['request', 'is_accepted', 'created_at']


class ReviewSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source='request.customer.username', read_only=True)

    class Meta:
        model = Review
        fields = ['id', 'request', 'customer_name', 'rating', 'comment', 'created_at']
        read_only_fields = ['request', 'created_at']


class ServiceRequestSerializer(serializers.ModelSerializer):
    customer_name = serializers.SerializerMethodField()
    worker_name = serializers.SerializerMethodField()
    category_name = serializers.CharField(source='worker.category.name', read_only=True)
    quote = QuoteSerializer(read_only=True)
    review = ReviewSerializer(read_only=True)

    class Meta:
        model = ServiceRequest
        fields = [
            'id', 'customer', 'customer_name', 'worker', 'worker_name',
            'category_name', 'problem_description', 'problem_image',
            'service_address', 'preferred_time', 'status', 'created_at',
            'quote', 'review'
        ]
        read_only_fields = ['customer', 'status', 'created_at']

    def get_customer_name(self, obj):
        return obj.customer.get_full_name() or obj.customer.username

    def get_worker_name(self, obj):
        return obj.worker.user.get_full_name() or obj.worker.user.username