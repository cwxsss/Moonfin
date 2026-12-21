/// 桌面端窗口自适应等比缩放画布。
///
/// 窗口宽度或高度大于基准设计尺寸（1280x720）时，将整个 UI 画布按窗口实际比例
/// 等比放大，而不是往画面里塞入更多缩小后的卡片与文字。
///
/// 仅在窗口大于基准尺寸时放大（缩放比 >= 1.0），小窗口保持 1.0 响应式布局；
/// 缩放比取宽高比中较小值，避免超宽屏或矮窗口导致纵向内容溢出。
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 桌面端基准设计画布尺寸（与默认 1280x720 窗口舒适显示比例一致）。
const double kDesktopDesignWidth = 1280.0;
const double kDesktopDesignHeight = 720.0;

/// 极端高分辨率下的最大缩放倍数上限。
const double kDesktopMaxAutoScale = 3.5;

/// 计算当前窗口尺寸对应的等比放大倍数（小于等于基准尺寸时返回 1.0）。
double desktopWindowScaleFor(Size realSize) {
  if (realSize.width <= 0 || realSize.height <= 0) return 1.0;
  final widthScale = realSize.width / kDesktopDesignWidth;
  final heightScale = realSize.height / kDesktopDesignHeight;
  return math.min(widthScale, heightScale).clamp(1.0, kDesktopMaxAutoScale);
}

/// 根据实际窗口尺寸与缩放倍数计算等比逻辑画布尺寸（保持原窗口宽高比）。
Size desktopWindowLogicalSize(Size realSize) {
  final scale = desktopWindowScaleFor(realSize);
  return Size(realSize.width / scale, realSize.height / scale);
}

/// 缩放倍数接近 1.0 时跳过 FittedBox，减少不必要的变换层开销。
bool desktopWindowScaleIsNegligible(Size realSize) =>
    (desktopWindowScaleFor(realSize) - 1.0).abs() < 0.005;

/// 将 [child] 按桌面端基准画布排版，并随窗口等比放大填满窗口。
class DesktopWindowScale extends StatelessWidget {
  const DesktopWindowScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final realSize = mq.size;
    if (desktopWindowScaleIsNegligible(realSize)) return child;

    final scale = desktopWindowScaleFor(realSize);
    final logicalSize = desktopWindowLogicalSize(realSize);
    EdgeInsets scaleInsets(EdgeInsets insets) => EdgeInsets.fromLTRB(
      insets.left / scale,
      insets.top / scale,
      insets.right / scale,
      insets.bottom / scale,
    );

    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: logicalSize.width,
        height: logicalSize.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: logicalSize,
            devicePixelRatio: mq.devicePixelRatio * scale,
            padding: scaleInsets(mq.padding),
            viewPadding: scaleInsets(mq.viewPadding),
            viewInsets: scaleInsets(mq.viewInsets),
          ),
          child: child,
        ),
      ),
    );
  }
}
