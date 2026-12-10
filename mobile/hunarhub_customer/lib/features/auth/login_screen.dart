import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isLogin = true;
  bool isLoading = false;

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController(text: 'Rajkot');

  Future<void> _submit() async {
    setState(() => isLoading = true);
    final dio = ApiClient.createDio();

    try {
      Response response;
      if (isLogin) {
        response = await dio.post('/auth/login/', data: {
          'username': _usernameController.text.trim(),
          'password': _passwordController.text.trim(),
        });
      } else {
        final names = _nameController.text.trim().split(' ');
        response = await dio.post('/auth/register/', data: {
          'username': _phoneController.text.trim(),
          'first_name': names.first,
          'last_name': names.length > 1 ? names.sublist(1).join(' ') : '',
          'phone': _phoneController.text.trim(),
          'password': _passwordController.text.trim(),
          'role': 'customer',
          'city': _cityController.text.trim(),
        });
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', response.data['access']);
      await prefs.setString('user_name', response.data['user']['full_name'] ?? 'Customer');
      await prefs.setString('user_city', response.data['user']['city'] ?? 'Rajkot');

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on DioException catch (e) {
      final msg = e.response?.data['detail'] ?? 'Authentication failed. Check server & credentials.';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg.toString())));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.obsidian,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(text: 'Hunar', style: TextStyle(color: AppColors.pureWhite)),
                      TextSpan(text: 'Hub', style: TextStyle(color: AppColors.warmGold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isLogin ? 'Welcome Back' : 'Create Account',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                isLogin
                    ? 'Sign in to book verified local professionals'
                    : 'Join HunarHub to hire skilled pros in your city',
                style: const TextStyle(color: AppColors.mutedSlate, fontSize: 15),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      if (!isLogin) ...[
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(labelText: 'Full Name'),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone Number (+91)'),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _cityController,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (isLogin) ...[
                        TextField(
                          controller: _usernameController,
                          decoration: const InputDecoration(labelText: 'Username or Phone'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Password'),
                      ),
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: isLoading ? null : _submit,
                        child: isLoading
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                            : Text(isLogin ? 'Sign In' : 'Create Customer Account'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  child: Text(
                    isLogin ? "Don't have an account? Sign Up" : 'Already have an account? Sign In',
                    style: const TextStyle(color: AppColors.obsidian, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}