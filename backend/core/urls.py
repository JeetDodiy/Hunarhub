from django.urls import path
from . import views

urlpatterns = [
    # Auth
    path('auth/register/', views.RegisterView.as_view(), name='register'),
    path('auth/login/', views.LoginView.as_view(), name='login'),

    # Discovery & Worker Profile
    path('categories/', views.CategoryListView.as_view(), name='categories'),
    path('workers/', views.WorkerListView.as_view(), name='worker-list'),
    path('workers/<int:pk>/', views.WorkerDetailView.as_view(), name='worker-detail'),
    path('worker/me/', views.WorkerMeView.as_view(), name='worker-me'),

    # Booking, Quotes & Reviews
    path('requests/', views.ServiceRequestListCreateView.as_view(), name='request-list-create'),
    path('requests/<int:pk>/quote/', views.SubmitQuoteView.as_view(), name='submit-quote'),
    path('quotes/<int:pk>/accept/', views.AcceptQuoteView.as_view(), name='accept-quote'),
    path('requests/<int:pk>/complete/', views.CompleteRequestView.as_view(), name='complete-request'),
    path('requests/<int:pk>/review/', views.SubmitReviewView.as_view(), name='submit-review'),
]