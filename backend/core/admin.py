from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import Category, Quote, Review, ServiceRequest, User, WorkerProfile


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    list_display = ('username', 'phone', 'role', 'city', 'is_staff')
    list_filter = ('role', 'city', 'is_active')
    search_fields = ('username', 'phone', 'email', 'city')
    fieldsets = UserAdmin.fieldsets + (
        ('HunarHub Profile', {'fields': ('role', 'phone', 'city', 'address')}),
    )
    add_fieldsets = UserAdmin.add_fieldsets + (
        ('HunarHub Profile', {'fields': ('role', 'phone', 'city', 'address')}),
    )


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ('id', 'name', 'is_active')
    list_filter = ('is_active',)
    search_fields = ('name',)


@admin.register(WorkerProfile)
class WorkerProfileAdmin(admin.ModelAdmin):
    list_display = ('user', 'category', 'skill_level', 'experience_years', 'is_verified', 'is_available', 'average_rating')
    list_filter = ('is_verified', 'is_available', 'skill_level', 'category')
    search_fields = ('user__username', 'user__first_name', 'user__phone')
    actions = ['approve_workers']

    @admin.action(description='Approve and verify selected workers')
    def approve_workers(self, request, queryset):
        queryset.update(is_verified=True)


@admin.register(ServiceRequest)
class ServiceRequestAdmin(admin.ModelAdmin):
    list_display = ('id', 'customer', 'worker', 'status', 'preferred_time', 'created_at')
    list_filter = ('status', 'created_at')
    search_fields = ('customer__username', 'worker__user__username', 'problem_description')


@admin.register(Quote)
class QuoteAdmin(admin.ModelAdmin):
    list_display = ('id', 'request', 'estimated_cost', 'is_accepted', 'created_at')
    list_filter = ('is_accepted',)


@admin.register(Review)
class ReviewAdmin(admin.ModelAdmin):
    list_display = ('id', 'request', 'rating', 'created_at')
    list_filter = ('rating',)