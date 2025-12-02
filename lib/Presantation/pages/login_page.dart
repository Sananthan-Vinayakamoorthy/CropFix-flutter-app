import 'package:flutter/material.dart';

// Assuming these imports lead to the correct files
import '../../Registration.dart';
import '../../dashboard_page.dart';
import 'package:provider/provider.dart';


// Import your AuthProvider (adjust path as necessary)
import '../providers/auth_provider.dart';

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // 2. REMOVE internal state logic (These variables are now in the Provider)
  // String _errorText = "";
  // bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 3. REMOVE _loginUser method entirely. Logic moves to AuthProvider.
  // The UI will call the provider's login function directly.

  @override
  Widget build(BuildContext context) {
    // 4. Use Consumer to listen for state changes from AuthProvider
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Local variables based on Provider state
        final isLoading = authProvider.status == AuthStatus.loading;
        final errorText = authProvider.errorText;

        // 5. Handle Navigation on SUCCESS outside the build tree,
        // or return a temporary loading screen while navigating.
        if (authProvider.status == AuthStatus.success) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => DashboardPage()),
            );
            // After successful navigation, reset the provider status
            // to prevent repeated navigation if the user comes back.
            authProvider.resetStatus();
          });
          // Return a placeholder while the navigation happens
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 6. Return the main UI, simplified for display
        return Scaffold(
          backgroundColor: Colors.green[50],
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      // ... (App logo, title, and other static UI elements remain here) ...

                      // Email Field
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextFormField(
                          controller: _emailController,
                          // ... (decorations and validator remain the same) ...
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Email is required';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(height: 20),

                      // Password Field
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          // ... (decorations and validator remain the same) ...
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is required';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(height: 25),

                      // Buttons Section
                      Container(
                        margin: const EdgeInsets.only(left: 20, right: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                // 7. Call the provider function when pressed
                                onPressed: isLoading
                                    ? null
                                    : () async {
                                  if (_formKey.currentState!.validate()) {
                                    await authProvider.loginUser(
                                      _emailController.text,
                                      _passwordController.text,
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[700],
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                ),
                                child: isLoading
                                    ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                                    : Text(
                                  'Login',
                                  style: TextStyle(fontSize: 18),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => AddUserPage()),
                                  );
                                },
                                // ... (Rest of button styling) ...
                                child: Text(
                                  'Register',
                                  style: TextStyle(fontSize: 18),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // 8. Display Error based on Provider state
                      if (errorText.isNotEmpty) ...[
                        SizedBox(height: 15),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.red[100]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red[700], size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  errorText, // <-- Displaying the Provider's error
                                  style: TextStyle(color: Colors.red[700]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// 9. REMEMBER to add the resetStatus() method to your AuthProvider.
// This is necessary to clear the success state after navigation.
/*
// Inside lib/presentation/providers/auth_provider.dart:
void resetStatus() {
  if (_status == AuthStatus.success) {
    _status = AuthStatus.initial;
    notifyListeners();
  }
}
*/