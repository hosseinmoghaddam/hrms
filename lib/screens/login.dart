import 'package:flutter/material.dart';
import '../services/erpnext_api.dart';
import '../services/auth_storage.dart';
import 'home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _siteController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  String _protocol = 'https';
  String? _error;

  List<Map<String, dynamic>> _savedAccounts = [];
  bool _showAccountsDropdown = false;

  @override
  void initState() {
    super.initState();
    _loadSavedAccounts();
  }

  Future<void> _loadSavedAccounts() async {
    final accounts = await AuthStorage.getSavedAccounts();
    setState(() {
      _savedAccounts = accounts;
    });
  }

  @override
  void dispose() {
    _siteController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateSite(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'آدرس سایت را وارد کنید';
    }
    return null;
  }

  void _onAccountSelected(Map<String, dynamic> account) {
    final site = account['site'] as String? ?? '';
    // Parse protocol and domain from site
    String protocol = 'https';
    String domain = site;
    if (site.startsWith('https://')) {
      protocol = 'https';
      domain = site.substring(8);
    } else if (site.startsWith('http://')) {
      protocol = 'http';
      domain = site.substring(7);
    }

    setState(() {
      _protocol = protocol;
      _siteController.text = domain;
      _usernameController.text = account['username'] as String? ?? '';
      _passwordController.text = account['password'] as String? ?? '';
      _showAccountsDropdown = false;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
    });

    if (!_formKey.currentState!.validate()) return;

    final site = '$_protocol://${_siteController.text.trim()}';
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _isLoading = true;
    });

    final result = await ErpNextApi.login(site, username, password);

    setState(() {
      _isLoading = false;
    });

    if (result.success) {
      // Save credentials if "Remember me" is checked
      if (_rememberMe) {
        await AuthStorage.saveAccount(
          site: site,
          username: username,
          password: password,
        );
      }

      // Save active session for auto-login
      if (result.cookie != null) {
        await AuthStorage.saveActiveSession(
          site: site,
          username: username,
          cookie: result.cookie!,
        );
      }

      String? user;
      if (result.cookie != null) {
        user = await ErpNextApi.getLoggedUser(site, result.cookie!);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            user: user,
            site: site,
            cookie: result.cookie,
          ),
        ),
      );
    } else {
      setState(() {
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1F36),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Top section with logo
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 50),
                    child: Column(
                      children: [
                        // Logo
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.business_center,
                            color: Color(0xFF1A1F36),
                            size: 50,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'HRMS',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom form section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Center(
                          child: Text(
                            'ورود به حساب کاربری',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1F36),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Site URL Field with protocol dropdown and saved accounts
                        Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                            children: [
                              // Protocol dropdown
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  children: [
                                    Icon(Icons.language, color: Colors.grey.shade600, size: 20),
                                    const SizedBox(width: 4),
                                    DropdownButton<String>(
                                      value: _protocol,
                                      underline: const SizedBox(),
                                      items: const [
                                        DropdownMenuItem(value: 'https', child: Text('https')),
                                        DropdownMenuItem(value: 'http', child: Text('http')),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) setState(() => _protocol = v);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 30,
                                color: Colors.grey.shade300,
                              ),
                              // URL input
                              Expanded(
                                child: TextFormField(
                                  controller: _siteController,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.left,
                                  decoration: InputDecoration(
                                    hintText: 'آدرس ERPNext',
                                    hintTextDirection: TextDirection.rtl,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                    suffixIcon: _savedAccounts.isNotEmpty
                                        ? IconButton(
                                            icon: Icon(
                                              _showAccountsDropdown ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                                              color: Colors.grey.shade600,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _showAccountsDropdown = !_showAccountsDropdown;
                                              });
                                            },
                                          )
                                        : null,
                                  ),
                                  validator: _validateSite,
                                  onTap: () {
                                    if (_savedAccounts.isNotEmpty) {
                                      setState(() {
                                        _showAccountsDropdown = true;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                            // Saved accounts dropdown
                            if (_showAccountsDropdown && _savedAccounts.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                            child: Column(
                              children: _savedAccounts.map((account) {
                                final site = account['site'] as String? ?? '';
                                final username = account['username'] as String? ?? '';
                                return InkWell(
                                  onTap: () => _onAccountSelected(account),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(color: Colors.grey.shade200),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.account_circle, color: Colors.blue.shade400, size: 32),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                username,
                                                style: const TextStyle(fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                site,
                                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(Icons.delete_outline, color: Colors.red.shade400, size: 20),
                                          onPressed: () async {
                                            await AuthStorage.deleteAccount(site);
                                            await _loadSavedAccounts();
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Username Field
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              hintText: 'نام کاربری',
                              prefixIcon: Icon(Icons.person_outline, color: Colors.grey.shade600),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty ? 'نام کاربری را وارد کنید' : null,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Password Field
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                      child: TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'رمز عبور',
                          prefixIcon: Icon(Icons.lock_outline, color: Colors.grey.shade600),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off : Icons.visibility,
                              color: Colors.grey.shade600,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (v) => v == null || v.isEmpty ? 'رمز عبور را وارد کنید' : null,
                      ),
                    ),

                        const SizedBox(height: 20),

                        // Remember me
                        Row(
                          children: [
                            const Text(
                              'مرا به خاطر بسپار',
                              style: TextStyle(fontSize: 14),
                            ),
                            const Spacer(),
                            Switch(
                              value: _rememberMe,
                              onChanged: (v) => setState(() => _rememberMe = v),
                              activeColor: const Color(0xFF1A1F36),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Error message
                        if (_error != null)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A1F36),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    'ورود',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

