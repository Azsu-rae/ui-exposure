import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class DocumentProcessingScreen extends StatefulWidget {
  const DocumentProcessingScreen({super.key});

  @override
  State<DocumentProcessingScreen> createState() =>
      _DocumentProcessingScreenState();
}

class _DocumentProcessingScreenState extends State<DocumentProcessingScreen> {
  bool _documentUploaded = false;
  bool _isProcessing = false;
  bool _showResults = false;

  final _extractedData = {
    'invoice_number': 'INV-2025-12345',
    'date': '2025-03-15',
    'vendor': 'TechZone DZ',
    'items': [
      {'name': 'Wireless Headphones', 'qty': 2, 'price': '8,500 DA'},
      {'name': 'USB-C Hub', 'qty': 1, 'price': '5,500 DA'},
    ],
    'subtotal': '22,500 DA',
    'tax': '4,275 DA',
    'total': '26,775 DA',
  };

  Future<void> _processDocument() async {
    setState(() {
      _isProcessing = true;
      _showResults = false;
    });

    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() {
        _isProcessing = false;
        _showResults = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Document Processing'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.primaryColor.withAlpha(204),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.smart_toy,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI-Powered OCR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Extract data from invoices and documents automatically',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Upload area
            GestureDetector(
              onTap: () {
                setState(() {
                  _documentUploaded = true;
                  _showResults = false;
                });
              },
              child: Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  color: _documentUploaded
                      ? Colors.grey.shade100
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _documentUploaded
                        ? AppTheme.successColor
                        : Colors.grey.shade300,
                    width: _documentUploaded ? 2 : 1,
                  ),
                ),
                child: _documentUploaded
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.description,
                            size: 56,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'invoice_march_2025.pdf',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '245 KB',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tap to upload a document',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'PDF, PNG, JPG supported',
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),
            // Process button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    _documentUploaded && !_isProcessing ? _processDocument : null,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_fix_high),
                label: Text(
                  _isProcessing ? 'Processing...' : 'Extract Data',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            // Processing animation
            if (_isProcessing) ...[
              const SizedBox(height: 32),
              Center(
                child: Column(
                  children: [
                    const SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'AI is analyzing the document...',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Results
            if (_showResults) ...[
              const SizedBox(height: 24),
              const Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: AppTheme.successColor,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Data Extracted Successfully',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.successColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Extracted data card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  _formatJson(),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: Color(0xFF9CDCFE),
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Structured view
              const Text(
                'Structured View',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    _dataRow('Invoice #', _extractedData['invoice_number'] as String),
                    _dataRow('Date', _extractedData['date'] as String),
                    _dataRow('Vendor', _extractedData['vendor'] as String),
                    const Divider(),
                    ...(_extractedData['items'] as List).map((item) {
                      final i = item as Map<String, dynamic>;
                      return _dataRow(
                        '${i['name']} x${i['qty']}',
                        i['price'] as String,
                      );
                    }),
                    const Divider(),
                    _dataRow('Subtotal', _extractedData['subtotal'] as String),
                    _dataRow('Tax (19%)', _extractedData['tax'] as String),
                    _dataRow(
                      'Total',
                      _extractedData['total'] as String,
                      isBold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dataRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isBold ? AppTheme.textPrimary : AppTheme.textSecondary,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isBold ? AppTheme.primaryColor : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatJson() {
    return '''
{
  "invoice_number": "INV-2025-12345",
  "date": "2025-03-15",
  "vendor": "TechZone DZ",
  "items": [
    {
      "name": "Wireless Headphones",
      "qty": 2,
      "price": "8,500 DA"
    },
    {
      "name": "USB-C Hub",
      "qty": 1,
      "price": "5,500 DA"
    }
  ],
  "subtotal": "22,500 DA",
  "tax": "4,275 DA",
  "total": "26,775 DA"
}''';
  }
}
