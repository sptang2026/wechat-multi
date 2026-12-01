// 生成蓝色系/自定义配色的微信双开图标（JXA，macOS 自带，无需装任何依赖）
// 用法： osascript -l JavaScript make-icon.js <out.png> <hex1> <hex2> <shadow.png> <bubbles.png> <tile-mask.png>
//   hex1 = 左上角颜色，hex2 = 右下角颜色
function run(argv) {
  ObjC.import('AppKit');

  var out = argv[0], c1 = argv[1], c2 = argv[2], shadowPath = argv[3],
      bubblesPath = argv[4], maskPath = argv[5];
  var S = 1024;

  if (!out || !c1 || !c2 || !shadowPath || !bubblesPath || !maskPath) {
    throw new Error('参数不足：make-icon.js <out.png> <hex1> <hex2> <shadow.png> <bubbles.png> <tile-mask.png>');
  }

  function color(hex) {
    if (!/^#[0-9a-fA-F]{6}$/.test(hex)) {
      throw new Error('颜色格式应为 #RRGGBB，收到：' + hex);
    }
    var h = hex.replace('#', '');
    return $.NSColor.colorWithCalibratedRedGreenBlueAlpha(
      parseInt(h.substr(0, 2), 16) / 255,
      parseInt(h.substr(2, 2), 16) / 255,
      parseInt(h.substr(4, 2), 16) / 255, 1);
  }

  var rep = $.NSBitmapImageRep.alloc
    .initWithBitmapDataPlanesPixelsWidePixelsHighBitsPerSampleSamplesPerPixelHasAlphaIsPlanarColorSpaceNameBytesPerRowBitsPerPixel(
      $(), S, S, 8, 4, true, false, $.NSCalibratedRGBColorSpace, 0, 0);

  var ctx = $.NSGraphicsContext.graphicsContextWithBitmapImageRep(rep);
  $.NSGraphicsContext.saveGraphicsState;
  $.NSGraphicsContext.setCurrentContext(ctx);

  var rect = $.NSMakeRect(0, 0, S, S);

  // 底板渐变（先铺满，最后用官方形状遮罩裁圆角与外边距）
  $.NSGradient.alloc.initWithStartingColorEndingColor(color(c1), color(c2))
    .drawInRectAngle(rect, -45);

  // 投影
  var shadow = $.NSImage.alloc.initWithContentsOfFile(shadowPath);
  if (shadow) shadow.drawInRectFromRectOperationFraction(rect, $.NSZeroRect, $.NSCompositingOperationSourceOver, 1.0);

  // 气泡
  var bubbles = $.NSImage.alloc.initWithContentsOfFile(bubblesPath);
  if (bubbles) bubbles.drawInRectFromRectOperationFraction(rect, $.NSZeroRect, $.NSCompositingOperationSourceOver, 1.0);

  // 用官方图标的 alpha 作为遮罩：外边距、圆角半径、气泡位置全部与官方一致
  var mask = $.NSImage.alloc.initWithContentsOfFile(maskPath);
  if (mask) mask.drawInRectFromRectOperationFraction(rect, $.NSZeroRect, $.NSCompositingOperationDestinationIn, 1.0);

  $.NSGraphicsContext.restoreGraphicsState;

  var png = rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $());
  png.writeToFileAtomically(out, true);
}
