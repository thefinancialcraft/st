import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'constants.dart';
import 'call_log_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  debugPrint(
    'Initializing Supabase with URL: ${SupabaseConstants.supabaseUrl}',
  );
  await Supabase.initialize(
    url: SupabaseConstants.supabaseUrl,
    anonKey: SupabaseConstants.supabaseAnonKey,
  );

  // Check if Supabase is properly initialized
  try {
    Supabase.instance.client;
    debugPrint('Supabase client initialized successfully');
  } catch (e) {
    debugPrint('Error initializing Supabase client: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '',
      theme: ThemeData(useMaterial3: true),
      home: const BlankScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class BlankScreen extends StatefulWidget {
  const BlankScreen({super.key});

  @override
  State<BlankScreen> createState() => _BlankScreenState();
}

class _BlankScreenState extends State<BlankScreen> {
  late CallLogService _callLogService;
  final List<String> _logMessages = [];
  bool _isProcessing = false;
  int _fetchedCount = 0;
  int _syncedCount = 0;
  final ScrollController _scrollController = ScrollController();

  // State to control visibility - show WebView by default
  bool _showSupabaseSetup = false;

  // WebView state
  bool _webViewLoading = false;
  String _webViewError = '';
  InAppWebViewController? _webViewController;
  Timer? _readyCheckTimer;

  @override
  void initState() {
    super.initState();
    _callLogService = CallLogService();
    _addLogMessage('App initialized. Ready to fetch and sync call logs.');

    // Test Supabase connection
    _testSupabaseConnection();
    // Start automatic in-app sync (runs while app is active)
    try {
      _callLogService.startAutoSync();
      _addLogMessage('Auto-sync started (in-app).');
    } catch (e) {
      _addErrorMessage('Failed to start auto-sync: $e');
    }
  }

  void _testSupabaseConnection() async {
    try {
      final supabase = Supabase.instance.client;
      // Try a simple query to test the connection
      final response = await supabase.from('call_logs').select().limit(1);
      _addLogMessage('Supabase connection test successful.');
      debugPrint('Supabase connection test response: $response');
    } catch (e) {
      _addErrorMessage('Supabase connection test failed: $e');
    }
  }

  void _addLogMessage(String message) {
    setState(() {
      _logMessages.insert(
        0,
        '[${DateTime.now().toString().split('.').first}] $message',
      );
    });
    // Auto-scroll to bottom when new messages are added
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
    debugPrint(message);
  }

  void _addErrorMessage(String message) {
    setState(() {
      _logMessages.insert(
        0,
        '[${DateTime.now().toString().split('.').first}] ERROR: $message',
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
    debugPrint('ERROR: $message');
  }

  void _copyLogsToClipboard() {
    final String allLogs = _logMessages.reversed.join('\n');
    Clipboard.setData(ClipboardData(text: allLogs));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logs copied to clipboard'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _handleStartButtonPressed() async {
    // Check if platform is iOS
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      _addErrorMessage('Call logs are not supported on iOS');
      // Show message that call logs are not supported on iOS
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Call logs are not supported on iOS'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // For Android, read and upload logs
    await _readAndUploadLogs();
  }

  Future<void> _sendFakeData() async {
    setState(() {
      _isProcessing = true;
    });

    _addLogMessage('Sending fake test data to Supabase...');

    try {
      final success = await _callLogService.sendFakeData();

      if (success) {
        _addLogMessage('Successfully sent fake test data to Supabase.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fake data sent successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        _addErrorMessage(
          'Failed to send fake test data to Supabase. Check the logs for more details.',
        );
      }
    } catch (e, stackTrace) {
      _addErrorMessage('Error sending fake data: $e');
      _addErrorMessage('Stack trace: $stackTrace');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _readAndUploadLogs() async {
    setState(() {
      _isProcessing = true;
      _fetchedCount = 0;
      _syncedCount = 0;
    });

    _addLogMessage('Starting call log fetch and sync process...');

    try {
      // Request permission
      _addLogMessage('Requesting permission to read call logs...');
      final hasPermission = await _callLogService.requestPermission();

      if (!hasPermission) {
        _addErrorMessage(
          'Permission denied. Cannot read call logs. Please grant permission in settings.',
        );
        // Show snackbar when permission is denied
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission required to read call logs'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      _addLogMessage('Permission granted. Reading call logs...');

      // Read call logs
      final callLogs = await _callLogService.readCallLogs();

      if (callLogs == null) {
        _addErrorMessage(
          'Error reading call logs. Please check device permissions.',
        );
        return;
      }

      if (callLogs.isEmpty) {
        _addLogMessage('No call logs found on device.');
        return;
      }

      setState(() {
        _fetchedCount = callLogs.length;
      });

      _addLogMessage('Successfully fetched $_fetchedCount call logs.');

      // Upload only new call logs using sync metadata
      _addLogMessage('Uploading new call logs to Supabase...');
      final uploadedCount = await _callLogService.uploadNewCallLogs();

      if (uploadedCount >= 0) {
        setState(() {
          _syncedCount = uploadedCount;
        });
        _addLogMessage(
          'Successfully uploaded $uploadedCount new call logs to Supabase.',
        );
      } else {
        _addErrorMessage(
          'Failed to sync call logs to Supabase. Please check your internet connection and Supabase configuration.',
        );
      }
    } catch (e, stackTrace) {
      _addErrorMessage('Unexpected error during process: $e');
      _addErrorMessage('Stack trace: $stackTrace');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top bar with three dots
          Container(
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: const BoxDecoration(
              color: Colors.blue,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // small left padding to align title visually
                const SizedBox(width: 8),
                // title centered but constrained so it doesn't push content
                Expanded(
                  child: Text(
                    '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16, // smaller font so it doesn't impact view
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                // three horizontal dots on the right
                IconButton(
                  icon: const Icon(Icons.more_horiz, color: Colors.white),
                  onPressed: () {
                    setState(() {
                      _showSupabaseSetup = !_showSupabaseSetup;
                    });
                  },
                  tooltip: 'Menu',
                ),
              ],
            ),
          ),

          // Content area - either Supabase Setup or WebView
          Expanded(
            child:
                _showSupabaseSetup
                    ? Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Status display
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _isProcessing ? 'Processing...' : 'Ready',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Fetched: $_fetchedCount | Synced: $_syncedCount',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Action buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton(
                                onPressed:
                                    _isProcessing
                                        ? null
                                        : _handleStartButtonPressed,
                                child:
                                    _isProcessing
                                        ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : const Text('Start'),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: _isProcessing ? null : _sendFakeData,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                ),
                                child: const Text('Send Fake Data'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          // Console log display with copy button
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  // Header with copy button
                                  Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Colors.grey,
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(8),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Console Log',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.copy,
                                            color: Colors.white,
                                          ),
                                          onPressed: _copyLogsToClipboard,
                                          tooltip: 'Copy logs to clipboard',
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Log messages
                                  Expanded(
                                    child: ListView.builder(
                                      controller: _scrollController,
                                      reverse: true,
                                      itemCount: _logMessages.length,
                                      itemBuilder: (context, index) {
                                        final message = _logMessages[index];
                                        final isErrorMessage = message.contains(
                                          'ERROR:',
                                        );
                                        return Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Text(
                                            message,
                                            style: TextStyle(
                                              color:
                                                  isErrorMessage
                                                      ? Colors.red
                                                      : Colors.green,
                                              fontFamily: 'monospace',
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    : Stack(
                      children: [
                        InAppWebView(
                          initialUrlRequest: URLRequest(
                            url: WebUri(
                              'https://thefinancialcraft.github.io/dumCrm/#',
                            ),
                          ),
                          initialSettings: InAppWebViewSettings(
                            useHybridComposition: true,
                          ),
                          onWebViewCreated: (controller) {
                            _webViewController = controller;
                            debugPrint('[WebView] onWebViewCreated');
                          },
                          onLoadStart: (controller, url) {
                            // page started loading - show spinner
                            debugPrint('[WebView] onLoadStart url=$url');
                            if (mounted) {
                              setState(() {
                                _webViewLoading = true;
                                _webViewError = '';
                              });
                            }
                            // start a periodic JS-ready check as a fallback for SPA pages
                            _readyCheckTimer?.cancel();
                            _readyCheckTimer = Timer.periodic(
                              const Duration(milliseconds: 500),
                              (timer) async {
                                try {
                                  final result = await controller
                                      .evaluateJavascript(
                                        source: 'document.readyState',
                                      );
                                  debugPrint(
                                    '[WebView] document.readyState -> $result',
                                  );
                                  if (result != null) {
                                    final ready =
                                        result.toString().toLowerCase();
                                    if (ready.contains('complete')) {
                                      if (mounted) {
                                        setState(() {
                                          _webViewLoading = false;
                                        });
                                      }
                                      timer.cancel();
                                    }
                                  }
                                } catch (e) {
                                  // ignore evaluation errors until page is ready
                                }
                              },
                            );
                          },
                          onLoadStop: (controller, url) {
                            // page finished loading according to WebView
                            debugPrint('[WebView] onLoadStop url=$url');
                            if (mounted) {
                              setState(() {
                                _webViewLoading = false;
                              });
                            }
                            // cancel JS-ready fallback
                            _readyCheckTimer?.cancel();
                            _readyCheckTimer = null;
                          },
                          onLoadError: (controller, url, code, message) {
                            // loading failed
                            debugPrint(
                              '[WebView] onLoadError url=$url code=$code message=$message',
                            );
                            if (mounted) {
                              setState(() {
                                _webViewLoading = false;
                                _webViewError = message;
                              });
                            }
                            _readyCheckTimer?.cancel();
                            _readyCheckTimer = null;
                          },
                          onProgressChanged: (controller, progress) {
                            debugPrint(
                              '[WebView] onProgressChanged progress=$progress',
                            );
                            // Some sites (SPA) never fire loadStop; use progress==100 as a fallback
                            if (progress == 100) {
                              if (mounted) {
                                setState(() {
                                  _webViewLoading = false;
                                });
                                _readyCheckTimer?.cancel();
                                _readyCheckTimer = null;
                              }
                            }
                          },
                          onConsoleMessage: (controller, consoleMessage) {
                            debugPrint(
                              '[WebView][console] ${consoleMessage.message}',
                            );
                          },
                        ),
                        if (_webViewLoading)
                          const Center(child: CircularProgressIndicator()),
                        if (_webViewError.isNotEmpty)
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error,
                                  size: 64,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Error: $_webViewError',
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    _webViewController?.reload();
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _readyCheckTimer?.cancel();
    _readyCheckTimer = null;
    super.dispose();
  }
}
