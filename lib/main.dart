import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'Presantation/pages/login_page.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'Presantation/providers/auth_provider.dart';



// Import pages
import 'registration.dart';      // <-- your Register page
import 'dashboard_page.dart';    // <-- dashboard page we created

void main() async {
  // 1. Ensure Flutter bindings are ready
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize necessary external services (Firebase)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Inject global state managers (Providers) and run the app
  runApp(
    // We use a MultiProvider for future scalability, even if we only have one now.
    // This makes adding new providers simple later (e.g., ThemeProvider, DataProvider).
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MyApp(),
    ),
  );
}
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Agri Doc', // Updated app name
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: LoginPage(),
    );
  }
}
//
// class LoginPage extends StatefulWidget {
//   @override
//   _LoginPageState createState() => _LoginPageState();
// }
//
// class _LoginPageState extends State<LoginPage> {
//   final TextEditingController _emailController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();
//   final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
//   String _errorText = "";
//   bool _isLoading = false;
//
//   @override
//   void dispose() {
//     _emailController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _loginUser() async {
//     if (_formKey.currentState!.validate()) {
//       try {
//         setState(() {
//           _errorText = "";
//           _isLoading = true;
//         });
//
//         final authResult = await FirebaseAuth.instance.signInWithEmailAndPassword(
//           email: _emailController.text.trim(),
//           password: _passwordController.text,
//         );
//
//         final user = authResult.user;
//
//         if (user != null) {
//           final users = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
//
//           if (users.exists) {
//             final data = users.data() as Map<String, dynamic>;
//             final role = data['role'];
//
//             if (role == 'user') {
//               Navigator.pushReplacement(
//                 context,
//                 MaterialPageRoute(builder: (context) => DashboardPage()),
//               );
//               return;
//             }
//           }
//
//           setState(() {
//             _errorText = "Invalid role.";
//             _isLoading = false;
//           });
//         }
//       } on FirebaseAuthException catch (e) {
//         setState(() {
//           _errorText = "Invalid Login Details.";
//           _isLoading = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Invalid login details. Please check your email and password.'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       } catch (e) {
//         print("Error: $e");
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.green[50],
//       body: SafeArea(
//         child: Center(
//           child: SingleChildScrollView(
//             child: Form(
//               key: _formKey,
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: <Widget>[
//                   // App logo/icon with agriculture theme
//                   Container(
//                     padding: EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.green.withOpacity(0.2),
//                           spreadRadius: 2,
//                           blurRadius: 8,
//                           offset: Offset(0, 2),
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       Icons.spa,
//                       size: 80,
//                       color: Colors.green[700],
//                     ),
//                   ),
//                   SizedBox(height: 20),
//                   Text(
//                     'Agri Doc',
//                     style: TextStyle(
//                       color: Colors.green[800],
//                       fontSize: 36,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                   SizedBox(height: 5),
//                   Text(
//                     'Your Farming Assistant',
//                     style: TextStyle(
//                       color: Colors.green[600],
//                       fontSize: 16,
//                     ),
//                   ),
//                   SizedBox(height: 30),
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     child: TextFormField(
//                       controller: _emailController,
//                       decoration: InputDecoration(
//                         labelText: 'Email',
//                         labelStyle: TextStyle(color: Colors.green[700]),
//                         prefixIcon: Icon(Icons.email, color: Colors.green[700]),
//                         filled: true,
//                         fillColor: Colors.white,
//                         focusedBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.green, width: 2.0),
//                           borderRadius: BorderRadius.circular(15),
//                         ),
//                         enabledBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.green),
//                           borderRadius: BorderRadius.circular(15),
//                         ),
//                       ),
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'Email is required';
//                         }
//                         return null;
//                       },
//                     ),
//                   ),
//                   SizedBox(height: 20),
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     child: TextFormField(
//                       controller: _passwordController,
//                       obscureText: true,
//                       decoration: InputDecoration(
//                         labelText: 'Password',
//                         labelStyle: TextStyle(color: Colors.green[700]),
//                         prefixIcon: Icon(Icons.lock, color: Colors.green[700]),
//                         filled: true,
//                         fillColor: Colors.white,
//                         focusedBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.green, width: 2.0),
//                           borderRadius: BorderRadius.circular(15),
//                         ),
//                         enabledBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.green),
//                           borderRadius: BorderRadius.circular(15),
//                         ),
//                       ),
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'Password is required';
//                         }
//                         return null;
//                       },
//                     ),
//                   ),
//                   SizedBox(height: 25),
//                   Container(
//                     margin: const EdgeInsets.only(left: 20, right: 20),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                       children: [
//                         Expanded(
//                           child: ElevatedButton(
//                             onPressed: _isLoading ? null : _loginUser,
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Colors.green[700],
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(15),
//                               ),
//                               padding: const EdgeInsets.symmetric(vertical: 15),
//                             ),
//                             child: _isLoading
//                                 ? SizedBox(
//                               height: 20,
//                               width: 20,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                               ),
//                             )
//                                 : Text(
//                               'Login',
//                               style: TextStyle(fontSize: 18),
//                             ),
//                           ),
//                         ),
//                         SizedBox(width: 10),
//                         Expanded(
//                           child: OutlinedButton(
//                             onPressed: _isLoading
//                                 ? null
//                                 : () {
//                               Navigator.push(
//                                 context,
//                                 MaterialPageRoute(builder: (context) => AddUserPage()),
//                               );
//                             },
//                             style: OutlinedButton.styleFrom(
//                               foregroundColor: Colors.green[700],
//                               side: BorderSide(color: Colors.green[700]!, width: 2),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(15),
//                               ),
//                               padding: const EdgeInsets.symmetric(vertical: 15),
//                             ),
//                             child: Text(
//                               'Register',
//                               style: TextStyle(fontSize: 18),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   if (_errorText.isNotEmpty) ...[
//                     SizedBox(height: 15),
//                     Container(
//                       padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//                       decoration: BoxDecoration(
//                         color: Colors.red[50],
//                         borderRadius: BorderRadius.circular(10),
//                         border: Border.all(color: Colors.red[100]!),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(Icons.error_outline, color: Colors.red[700], size: 20),
//                           SizedBox(width: 10),
//                           Expanded(
//                             child: Text(
//                               _errorText,
//                               style: TextStyle(color: Colors.red[700]),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ]
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }