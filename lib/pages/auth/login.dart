import 'package:flutter/material.dart';
import 'package:influx/pages/auth/otp.dart';
import 'package:influx/widgets/page_padding.dart';
import '../../theme.dart';
import '../../services/auth_service.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => LoginPageState();
}

  class LoginPageState extends State<LoginPage>{

    final emailContent = TextEditingController();

    AuthService auth = AuthService();

    @override
    Widget build(BuildContext context) {
      final screenWidth = MediaQuery.of(context).size.width;
      final isWide = screenWidth >= AppBreakpoints.tablet;

      return Scaffold(
        resizeToAvoidBottomInset: false,
        body: PagePadding(
          constrainWidth: true,
          child: isWide ? _buildWideLayout() : _buildNarrowLayout(),
        ),
      );
    }

    /// Two-panel layout for wide screens: logo card on the left,
    /// form card on the right, equal height, centered on screen.
    Widget _buildWideLayout() {
      return Center(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: _buildLogoPanel(),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 6,
                child: _buildFormPanel(),
              ),
            ],
          ),
        ),
      );
    }

    Widget _buildLogoPanel() {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.backgroundAccent,
          borderRadius: BorderRadius.circular(48),
          border: Border.all(
            color: AppColors.containerBorder.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Image.asset(
              'assets/logo/logo.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    Widget _buildFormPanel() {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 48),
        decoration: BoxDecoration(
          color: AppColors.containerBackground,
          borderRadius: BorderRadius.circular(48),
          border: Border.all(
            color: AppColors.containerBorder.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _buildFormFields(),
        ),
      );
    }

    /// Original single-column layout for narrow screens.
    Widget _buildNarrowLayout() {
      return Stack(
        children: [
          Positioned(
            top: 90,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                'assets/logo/logo.png',
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _buildFormFields(),
            ),
          ),
        ],
      );
    }

    List<Widget> _buildFormFields() {
      return [
        Text(
          'Email',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),

        SizedBox(height: 8),

        SizedBox(
          height: 56,
          child: TextFormField(
            controller: emailContent,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.inputBackground,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.inputBorder,
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.inputBorder,
                  width: 2,
                ),
              ),
            ),
          ),
        ),

        SizedBox(height: 25),

        Center(
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () async {
                String email= emailContent.text.trim().toLowerCase();

                if(email.isEmpty){
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        duration: Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                            "Inserisci l'email",
                        ),
                    )
                  );
                }else{
                  String? result= await auth.loginWithEmail(email);

                  if (!context.mounted) {
                    return;
                  }

                  if(result!=null){
                    showDialog(
                        context: context,
                        builder: (builder){
                          return AlertDialog(
                            title: Text(
                                "Qualcosa è andato storto",
                            ),
                            content: Text(
                                result,
                            ),
                            actions: [
                              SizedBox(
                                width: double.infinity,
                                height: 40,
                                child:  ElevatedButton(
                                    onPressed: (){
                                      Navigator.pop(context);
                                    },
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.all(0)
                                  ),
                                  child: Text(
                                      "Chiudi",
                                  ),
                                ),
                              )
                            ],
                          );
                        }
                    );

                  }else{
                    Navigator.push(context,MaterialPageRoute(builder: (context)=> OtpPage(email: email,)));
                  }

                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.btnBackground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                  side: BorderSide(
                    color: AppColors.btnBorder,
                    width: 1,
                  ),
                ),
              ),
              child: Text(
                "Continua",
                style: AppTypography.containerTitle
              ),
            ),
          ),
        ),

        SizedBox(height: 32),

        Row(
          children: [
            Expanded(
              child: Container(
                height: 1,
                color: AppColors.white.withValues(alpha: 0.5),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text("Oppure", style: AppTypography.containerBody.copyWith(color: AppColors.white)),
            ),
            Expanded(
              child: Container(
                height: 1,
                color: AppColors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),

        SizedBox(height: 24),

        SizedBox(
          height: 65,
          width: double.infinity,
          child: TextButton.icon(
              onPressed: () async{
                await auth.loginWithGoogle();
                // Auth state change is handled by RootApp's
                // listener which restarts the app with fresh providers.
              },
              icon: Image.asset(
                'assets/icon/iconGoogle.png',
                height: 36,
                width: 36,
              ),
              label: Text("Continua con Google", style: AppTypography.containerTitle,),
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)
              ),
              backgroundColor: AppColors.inputBackground,
              side: BorderSide(
                color: AppColors.inputBorder,
                width: 1
              )
            ),
          ),
        ),
      ];
    }
  }
