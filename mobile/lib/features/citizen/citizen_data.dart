import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

class CitizenReport {
  CitizenReport({
    required this.id,
    required this.title,
    required this.area,
    required this.road,
    required this.severity,
    required this.status,
    required this.date,
    required this.description,
    this.category = 'Pothole',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String area;
  final String road;
  final String severity;
  String status;
  final DateTime date;
  final String description;
  final String category;
  final double? latitude;
  final double? longitude;

  static List<CitizenReport> samples = [
    CitizenReport(
      id: 'RDR-2026-0148',
      title: 'Deep pothole near bus stop',
      area: 'F-7',
      road: 'Jinnah Super Market Road',
      severity: 'High',
      status: 'In Progress',
      date: DateTime(2026, 12, 6),
      description:
          'A deep pothole in the left lane is causing vehicles to swerve near the bus stop.',
      category: 'Pothole',
      latitude: 33.7215,
      longitude: 73.0561,
    ),
    CitizenReport(
      id: 'RDR-2026-0122',
      title: 'Cracked road surface',
      area: 'G-10',
      road: 'Khattak Road',
      severity: 'Medium',
      status: 'Verified',
      date: DateTime(2026, 12, 2),
      description: 'Long cracks are spreading across one lane of the road.',
      category: 'Crack',
      latitude: 33.6798,
      longitude: 73.0185,
    ),
    CitizenReport(
      id: 'RDR-2026-0091',
      title: 'Damaged manhole cover',
      area: 'I-8',
      road: 'Service Road East',
      severity: 'Critical',
      status: 'Completed',
      date: DateTime(2026, 11, 28),
      description: 'The cover is broken and sits below the road surface.',
      category: 'Broken Edge',
      latitude: 33.6684,
      longitude: 73.0748,
    ),
    CitizenReport(
      id: 'RDR-2026-0151',
      title: 'Standing rainwater blocking lane',
      area: 'Blue Area',
      road: 'Jinnah Avenue',
      severity: 'High',
      status: 'Submitted',
      date: DateTime(2026, 12, 7),
      description: 'Clogged storm drain causing water pooling along the curb.',
      category: 'Flooding',
      latitude: 33.7077,
      longitude: 73.0501,
    ),
    CitizenReport(
      id: 'RDR-2026-0152',
      title: 'Faded pedestrian crossing sign',
      area: 'F-6',
      road: 'Ataturk Avenue',
      severity: 'Low',
      status: 'Verified',
      date: DateTime(2026, 12, 5),
      description: 'School zone warning sign is bent and barely visible.',
      category: 'Signage',
      latitude: 33.7294,
      longitude: 73.0752,
    ),
    CitizenReport(
      id: 'RDR-2026-0153',
      title: 'Broken asphalt shoulder near turn',
      area: 'G-10',
      road: 'G-10 Markaz Road',
      severity: 'Medium',
      status: 'Submitted',
      date: DateTime(2026, 12, 8),
      description: 'Road edge crumbling beside the service lane turn.',
      category: 'Broken Edge',
      latitude: 33.6835,
      longitude: 73.0252,
    ),
  ];
}

const islamabadAreas = <String, List<String>>{
  'F-6': ['Nazimuddin Road', 'Ataturk Avenue', 'School Road'],
  'F-7': ['Jinnah Super Market Road', 'College Road', 'F-7 Markaz Road'],
  'G-10': ['Khattak Road', 'Service Road North', 'G-10 Markaz Road'],
  'I-8': ['Service Road East', 'I-8 Markaz Road', 'Street 12'],
  'Blue Area': ['Jinnah Avenue', 'Faisal Avenue', 'Khayaban-e-Iqbal'],
};

const islamabadAreaCenters = <String, LatLng>{
  'F-6': LatLng(33.7294, 73.0752),
  'F-7': LatLng(33.7215, 73.0561),
  'G-10': LatLng(33.6798, 73.0185),
  'I-8': LatLng(33.6684, 73.0748),
  'Blue Area': LatLng(33.7077, 73.0501),
};

Color reportStatusColor(String status) => switch (status) {
      'Completed' => const Color(0xFF36724A),
      'In Progress' => const Color(0xFF315F8C),
      'Verified' => const Color(0xFF655C8A),
      _ => const Color(0xFF756C5B),
    };
