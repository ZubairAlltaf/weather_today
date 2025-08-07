import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:weatherforcast/screens/weather_home_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return IntroductionScreen(
      pages: [
        PageViewModel(
          title: 'Welcome to Weatherify App',
          body: 'Get Realtime Weather Updates',
          image: const Icon(Icons.directions_bike, size: 150),
          decoration: const PageDecoration(
            titleTextStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            bodyTextStyle: TextStyle(fontSize: 18),
            pageColor: Colors.blue,
          ),
        ),
        PageViewModel(
          title: 'Exclusive Offers',
          body: 'Get 30% off on selected items.',
          image: const Icon(Icons.local_offer, size: 150),
          decoration: const PageDecoration(
            titleTextStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            bodyTextStyle: TextStyle(fontSize: 18),
            pageColor: Colors.blue,
          ),
        ),
        PageViewModel(
          title: 'Start Shopping',
          body: 'Explore now and ride in style.',
          image: const Icon(Icons.shopping_cart, size: 150),
          decoration: const PageDecoration(
            titleTextStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            bodyTextStyle: TextStyle(fontSize: 18),
            pageColor: Colors.blue,
          ),
        ),
      ],
      done: const Text('Get Started', style: TextStyle(fontWeight: FontWeight.bold)),
      onDone: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WeatherHomeScreen()),
      ),
      next: const Icon(Icons.arrow_forward),
      skip: const Text('Skip'),
      showSkipButton: true,
      dotsDecorator: const DotsDecorator(
        activeColor: Colors.blue,
        size: Size(10, 10),
        activeSize: Size(22, 10),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(25)),
        ),
      ),
    );
  }
}