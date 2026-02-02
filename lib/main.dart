import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/calendar_screen.dart';
import 'screens/flames_screen.dart';
import 'screens/programming_setup_screen.dart';

void main() {
  runApp(const HamsterHustleApp());
}

class HamsterHustleApp extends StatelessWidget {
  const HamsterHustleApp({super.key});

  @override
  Widget build(BuildContext context) {
    final Color seed = const Color(0xFF8E7AB5);
    return MaterialApp(
      title: 'Hamster Hustle',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        textTheme: GoogleFonts.poppinsTextTheme(),
        useMaterial3: true,
      ),
      home: const _Home(),
      routes: <String, WidgetBuilder>{
        '/programming-setup': (_) => const ProgrammingSetupScreen(),
        '/flames': (_) => const FlamesScreen(),
        '/calendar': (_) => const CalendarScreen(),
      },
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(title: const Text('Programmer\'s Tracker')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Dancing hamster GIF
              Image.asset(
                'assets/images/hamster.gif',
                height: 200,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const SizedBox(
                    height: 200,
                    child: Center(
                      child: Icon(Icons.image, size: 64, color: Colors.grey),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Ready to code? 💻',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (isWideScreen) ...[
                // Wide screen: buttons in a responsive grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final double buttonWidth =
                        (constraints.maxWidth - 32) / 3; // Account for spacing
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: buttonWidth,
                          child: ElevatedButton.icon(
                            onPressed:
                                () => Navigator.pushNamed(
                                  context,
                                  '/programming-setup',
                                ),
                            icon: const Icon(Icons.settings),
                            label: const Text('Programming Setup'),
                            style: ElevatedButton.styleFrom(
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: buttonWidth,
                          child: OutlinedButton.icon(
                            onPressed:
                                () => Navigator.pushNamed(context, '/calendar'),
                            icon: const Icon(Icons.calendar_month),
                            label: const Text('Calendar'),
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: buttonWidth,
                          child: OutlinedButton.icon(
                            onPressed:
                                () => Navigator.pushNamed(context, '/flames'),
                            icon: const Icon(
                              Icons.local_fire_department,
                              color: Colors.orange,
                            ),
                            label: const Text('Flames'),
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ] else ...[
                // Narrow screen: buttons stacked vertically
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        () =>
                            Navigator.pushNamed(context, '/programming-setup'),
                    icon: const Icon(Icons.settings),
                    label: const Text('Programming Setup'),
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/calendar'),
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Calendar'),
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/flames'),
                    icon: const Icon(
                      Icons.local_fire_department,
                      color: Colors.orange,
                    ),
                    label: const Text('Flames'),
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
