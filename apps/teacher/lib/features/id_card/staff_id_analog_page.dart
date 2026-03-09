import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:google_fonts/google_fonts.dart';

class StaffIdAnalogPage extends StatelessWidget {
  const StaffIdAnalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),
                        _buildRealIdCard(),
                        const SizedBox(height: 40),
                        const Text('Scan this code at entry points', style: TextStyle(color: Colors.white54)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Text('STAFF ID CARD', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildRealIdCard() {
    return Hero(
      tag: 'digital_id',
      child: Container(
        width: double.infinity,
        height: 520,
        decoration: BoxDecoration(
          color: Colors.white,
          gradient: const LinearGradient(
            colors: [Color(0xFFE0E0E0), Color(0xFFF5F5F5)], 
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              bottom: -50,
              right: -50,
              child: Opacity(
                opacity: 0.05,
                child: const Icon(Icons.school, size: 300, color: Colors.black),
              ),
            ),
            
            Container(
              height: 100,
              decoration: const BoxDecoration(
                color: AppTheme.teacherPrimary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.school, color: Colors.white, size: 40),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('INSTITUTE OF TECHNOLOGY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('EST. 1995', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),

            Positioned(
              top: 60,
              left: 20,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  radius: 50,
                  backgroundImage: NetworkImage('https://i.pravatar.cc/300?img=53'),
                ),
              ),
            ),

            Padding(
               padding: const EdgeInsets.only(top: 170, left: 24, right: 24),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   const Text('MICHAEL JOHNSON', style: TextStyle(color: Colors.black87, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                   Text('Associate Professor - CS', style: TextStyle(color: Colors.grey.shade700, fontSize: 16)),
                   const SizedBox(height: 24),
                   
                   _buildIdField('STAFF ID', 'EMP-2018-042'),
                   const SizedBox(height: 16),
                   _buildIdField('JOINING DATE', 'AUG 2018'),
                   const SizedBox(height: 16),
                   _buildIdField('BLOOD GROUP', 'O+'),
                   
                   const Spacer(),
                   Row(
                     crossAxisAlignment: CrossAxisAlignment.end,
                     children: [
                       Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                           Text('Johnson.', style: GoogleFonts.dancingScript(fontSize: 24, color: Colors.black54)),
                           Container(height: 1, width: 80, color: Colors.black26),
                           const SizedBox(height: 4),
                           const Text('Authorized Signature', style: TextStyle(fontSize: 10, color: Colors.black45)),
                         ],
                       ),
                       const Spacer(),
                       Container(
                         padding: const EdgeInsets.all(4),
                         decoration: BoxDecoration(border: Border.all(color: Colors.black12)),
                         child: const Icon(Icons.qr_code_2, size: 80, color: Colors.black),
                       ),
                     ],
                   ),
                   const SizedBox(height: 24),
                 ],
               ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdField(String label, String value) {
    return Row(
      children: [
        SizedBox(width: 100, child: Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.bold))),
        Text(value, style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
