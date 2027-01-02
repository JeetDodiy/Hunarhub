from django.contrib.auth.models import AbstractUser
from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models


class User(AbstractUser):
    ROLE_CHOICES = (
        ('customer', 'Customer'),
        ('worker', 'Worker'),
        ('admin', 'Admin'),
    )
    role = models.CharField(max_length=10, choices=ROLE_CHOICES, default='customer')
    phone = models.CharField(max_length=15, unique=True)
    city = models.CharField(max_length=100, default='Rajkot')
    address = models.TextField(blank=True)

    REQUIRED_FIELDS = ['email', 'phone', 'city']

    def __str__(self):
        return f"{self.username} ({self.role})"


class Category(models.Model):
    name = models.CharField(max_length=100, unique=True)
    icon = models.ImageField(upload_to='categories/', blank=True, null=True)
    is_active = models.BooleanField(default=True)

    class Meta:
        verbose_name_plural = 'Categories'

    def __str__(self):
        return self.name


class WorkerProfile(models.Model):
    SKILL_LEVELS = (
        ('beginner', 'Beginner'),
        ('intermediate', 'Intermediate'),
        ('expert', 'Expert'),
    )
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='worker_profile')
    category = models.ForeignKey(Category, on_delete=models.SET_NULL, null=True, related_name='workers')
    experience_years = models.PositiveIntegerField(default=0)
    skill_level = models.CharField(max_length=15, choices=SKILL_LEVELS, default='beginner')
    bio = models.TextField(blank=True)
    id_proof = models.ImageField(upload_to='id_proofs/', blank=True, null=True)
    is_verified = models.BooleanField(default=False)
    is_available = models.BooleanField(default=True)
    average_rating = models.DecimalField(max_digits=3, decimal_places=2, default=0.00)

    def __str__(self):
        return f"{self.user.get_full_name() or self.user.username} - {self.category}"


class ServiceRequest(models.Model):
    STATUS_CHOICES = (
        ('pending', 'Pending'),
        ('quoted', 'Quoted'),
        ('accepted', 'Accepted'),
        ('completed', 'Completed'),
        ('cancelled', 'Cancelled'),
    )
    customer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='customer_requests')
    worker = models.ForeignKey(WorkerProfile, on_delete=models.CASCADE, related_name='worker_requests')
    problem_description = models.TextField()
    problem_image = models.ImageField(upload_to='problems/', blank=True, null=True)
    service_address = models.TextField(blank=True)
    preferred_time = models.CharField(max_length=50, default='As Soon As Possible')
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='pending')
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Request #{self.id} - {self.customer.username} to {self.worker.user.username}"


class Quote(models.Model):
    request = models.OneToOneField(ServiceRequest, on_delete=models.CASCADE, related_name='quote')
    estimated_cost = models.DecimalField(max_digits=10, decimal_places=2)
    worker_notes = models.TextField(blank=True)
    is_accepted = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Quote ₹{self.estimated_cost} for Request #{self.request.id}"


class Review(models.Model):
    request = models.OneToOneField(ServiceRequest, on_delete=models.CASCADE, related_name='review')
    rating = models.PositiveSmallIntegerField(
        validators=[MinValueValidator(1), MaxValueValidator(5)]
    )
    comment = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.rating}★ for Request #{self.request.id}"