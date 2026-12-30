import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moonfin/util/fullscreen_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The window_manager calls that change the window while it enters and
  /// leaves fullscreen, with the title bar style spelled out.
  Future<List<String>> enterAndLeaveFullscreen(
    TargetPlatform platform, {
    required bool maximized,
  }) async {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    var fullscreen = false;
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('window_manager'), (
          call,
        ) async {
          switch (call.method) {
            case 'isFullScreen':
              return fullscreen;
            case 'isMaximized':
              return maximized;
            case 'isVisible':
              return true;
            case 'setFullScreen':
              fullscreen = (call.arguments as Map)['isFullScreen'] as bool;
              calls.add('setFullScreen:$fullscreen');
              return null;
            case 'setTitleBarStyle':
              calls.add(
                'setTitleBarStyle:${(call.arguments as Map)['titleBarStyle']}',
              );
              return null;
          }
          if (!call.method.startsWith('is')) calls.add(call.method);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('window_manager'),
            null,
          ),
    );

    // Repeated requests must not overwrite the pre-fullscreen window state.
    await FullscreenHelper.setFullscreen(true);
    await FullscreenHelper.setFullscreen(true);
    await FullscreenHelper.setFullscreen(false);
    await FullscreenHelper.setFullscreen(false);
    return calls;
  }

  test('Windows restores the title bar and prior maximized state', () async {
    expect(
      await enterAndLeaveFullscreen(TargetPlatform.windows, maximized: true),
      [
        'setTitleBarStyle:hidden',
        'setFullScreen:true',
        'setFullScreen:false',
        'setTitleBarStyle:normal',
        'maximize',
      ],
    );
  });

  test('Windows restores the title bar without maximizing a normal window', () async {
    expect(
      await enterAndLeaveFullscreen(TargetPlatform.windows, maximized: false),
      ['setFullScreen:true', 'setFullScreen:false', 'setTitleBarStyle:normal'],
    );
  });

  test('a zoomed window is never unzoomed on macOS', () async {
    expect(
      await enterAndLeaveFullscreen(TargetPlatform.macOS, maximized: true),
      ['setFullScreen:true', 'setFullScreen:false'],
    );
  });

  test('a maximized window is still restored on Linux', () async {
    expect(
      await enterAndLeaveFullscreen(TargetPlatform.linux, maximized: true),
      ['unmaximize', 'setFullScreen:true', 'setFullScreen:false', 'maximize'],
    );
  });

  group('maximizedAfterWindowEvent', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('follows maximize and unmaximize and ignores the rest', () {
      expect(
        FullscreenHelper.maximizedAfterWindowEvent('maximize', false),
        true,
      );
      expect(
        FullscreenHelper.maximizedAfterWindowEvent('unmaximize', true),
        false,
      );
      expect(FullscreenHelper.maximizedAfterWindowEvent('resize', true), true);
    });

    test('leaving fullscreen on Windows means the window was restored', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(
        FullscreenHelper.maximizedAfterWindowEvent('leave-full-screen', true),
        false,
      );
    });

    test('leaving fullscreen on macOS keeps the window zoomed', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(
        FullscreenHelper.maximizedAfterWindowEvent('leave-full-screen', true),
        true,
      );
    });
  });
}
