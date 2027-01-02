import Foundation

// What Core Image tells about its filters: names, categories, kinds of values, defaults and ranges, as its `attributes` have them on iOS 27.

/// A line for each filter: name without CI, shown name if it isn't the same in words, categories, first iOS, more outputs, and the values that it takes. A value has
/// its key without "input", class, type, shown name, default, least and greatest value, both ends of a slider, and the value that changes nothing.
private let table = #"""
AccordionFoldTransition||nVH|8||Image:I:Image;TargetImage:I:Image;BottomHeight:N:Distance::0:0;NumberOfFolds:N:Scalar:Number of Folds:3:1:50:1:10;FoldShadowAmount:N:Scalar::0.1:0:1:0:1;Time:N:Time::0:0:1:0:1:0
AdditionCompositing|Addition|oVINH|5||Image:I:Image;BackgroundImage:I:Image
AffineClamp||tVH|6||Image:I:Image;Transform:T:Transform
AffineTile||tVH|6||Image:I:Image;Transform:T:Transform
AffineTransform||mVH|5||Image:I:Image;Transform:T:Transform
AreaAlphaWeightedHistogram||uV|18|outputImageMPS,outputImageNonMPS,outputData|Image:I:Image;Extent:V:Rectangle::0 0 0 0;Scale:N:Scalar::1:0::0:1;Count:N:Scalar::64:1:2048:10:1000
AreaAverage||uVH|9|outputImageNonMPS:|Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaAverageMaximumRed|Area Average and Maximum Red|uVH|19||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaBoundsRed||uVH|18||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaHistogram||uV|8|outputData,outputImageMPS,outputImageNonMPS|Image:I:Image;Extent:V:Rectangle::0 0 0 0;Scale:N:Scalar::1:0::0:1;Count:N:Scalar::64:1:2048:10:1000
AreaLogarithmicHistogram||uVH|16|outputData,outputImageMPS,outputImageNonMPS|Image:I:Image;Extent:V:Rectangle::0 0 0 0;Scale:N:Scalar::1:0::0:1;Count:N:Scalar::64:1:2048:10:1000;MinimumStop:N:Scalar::-10:::-12:-4;MaximumStop:N:Scalar::4:::0:8
AreaMaximum||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaMaximumAlpha||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaMinMax|Area Min and Max|uVH|12|outputImageMPS:,outputImageNonMPS|Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaMinMaxRed|Area Min and Max Red|uVH|11||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaMinimum||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AreaMinimumAlpha||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
AttributedTextImageGenerator||gV|11||Text:NSAttributedString;ScaleFactor:N:Scalar::1:0::1:4;Padding:N:Integer::0:0:200:0:50
AztecCodeGenerator||g|8|outputCGImage|Message:D;CorrectionLevel:N:Integer::23:5:95:5:95;Layers:N:Integer:::1:32:1:32;CompactStyle:N:Boolean:::0:1:0:1
BarcodeGenerator||gV|11|outputCGImageForQRCodeDescriptor,outputCGImageForAztecCodeDescriptor,outputCGImageForPDF417CodeDescriptor,outputCGImageForDataMatrixCodeDescriptor,outputCGImage|BarcodeDescriptor:CIBarcodeDescriptor
BarsSwipeTransition||nVH|6||Image:I:Image;TargetImage:I:Image;Angle:N:Angle::3.141592654:::0:6.283185307:0;Width:N:Distance::30:2::2:300;BarOffset:N:Scalar::10:1::1:100;Time:N:Time::0:0:1:0:1:0
BicubicScaleTransform||mVNH|11||Image:I:Image;Scale:N:Scalar::1:0::0.05:100:1;AspectRatio:N:Scalar::1:0::0.5:2:1;B:N:Scalar::0:0:1:0:1;C:N:Scalar::0.75:0:1:0:1
BlendWithAlphaMask||yVH|7||Image:I:Image;BackgroundImage:I:Image;MaskImage:I:Image
BlendWithBlueMask||yVH|11||Image:I:Image;BackgroundImage:I:Image;MaskImage:I:Image
BlendWithMask||yVH|6||Image:I:Image;BackgroundImage:I:Image;MaskImage:I:Image
BlendWithRedMask||yVH|11||Image:I:Image;BackgroundImage:I:Image;MaskImage:I:Image
Bloom||yVH|6||Image:I:Image;Radius:N:Distance::10:0::0:100:0;Intensity:N:Scalar::0.5:0::0:1:0
BlurredRectangleGenerator||gH|17||Extent:V:Rectangle::0 0 100 100;Sigma:N:Distance::10:0::0:100;Color:C:Color::1 1 1 1
BlurredRoundedRectangleGenerator||gH|19||Extent:V:Rectangle::0 0 100 100;Radius:N:Distance::10:0::0:100;Smoothness:N:Distance::0:0:1:0:1;Sigma:N:Distance::10:0::0:100;Color:C:Color::1 1 1 1
BokehBlur||bVH|11||Image:I:Image;Radius:N:Distance::20:0:500:0:100;RingAmount:N:Scalar::0:0:1:0:1;RingSize:N:Scalar::0.1:0:0.2:0:0.2;Softness:N:Scalar::1:0:10:0.25:0.4
BoxBlur||bVH|9||Image:I:Image;Radius:N:Distance::10:1::1:100
BumpDistortion||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::300:0::0:600;Scale:N:Scalar::0.5:::-1:1:0
BumpDistortionLinear||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::300:0::0:600:0;Angle:N:Angle::0:::0:6.283185307:0;Scale:N:Scalar::0.5:-1::0:1:1
CMYKHalftone||hV|9||Image:I:Image;Center:V:Position::150 150;Width:N:Distance::6:-2::2:100:6;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Sharpness:N:Distance::0.7:0::0:1;GCR:N:Scalar:Gray Component Replacement:1:0::0:1:1;UCR:N:Scalar:Under Color Removal:0.5:0::0:1:0.5
CameraCalibrationLensCorrection|Lens Correction for AVC|dVH|12||Image:I:Image;AVCameraCalibrationData:AVCameraCalibrationData::AVCameraCalibrationData;UseInverseLookUpTable:N:Boolean:Use Inverse Lookup Table:0
CannyEdgeDetector||yVH|17||Image:I:Image;GaussianSigma:N:Scalar::1.6:0::0:5;Perceptual:N:Boolean::0:0:1;ThresholdHigh:N:Scalar::0.05:0::0:0.4;ThresholdLow:N:Scalar::0.02:0::0:0.2;HysteresisPasses:N:Integer::1:0:20:0:5
CheckerboardGenerator|Checkerboard|gVH|5||Center:V:Position::150 150;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1;Width:N:Distance::80:::0:800;Sharpness:N:Scalar::1:0:1:0:1
CircleSplashDistortion||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::150:0::0:1000
CircularScreen||hV|6||Image:I:Image;Center:V:Position::150 150;Width:N:Distance::6:1::2:50;Sharpness:N:Scalar::0.7:0:1:0:1
CircularWrap|Circular Wrap Distortion|dVH|9||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::150:0::0:600;Angle:N:Angle::0:::-3.141592654:3.141592654:0
Clamp||tVH|10||Image:I:Image;Extent:V:Rectangle::0 0 0 0
CodabarBarcodeGenerator||g|27|outputCGImage|Message:D;QuietSpace:N:Integer::10:0:100:0:20;BarcodeHeight:N:Integer::32:1:500:1:50
Code128BarcodeGenerator|Code 128 Barcode Generator|g|8|outputCGImage|Message:D;QuietSpace:N:Integer::10:0:100:0:20;BarcodeHeight:N:Integer::32:1:500:1:50
Code39BarcodeGenerator|Code 39 Barcode Generator|g|27|outputCGImage|Message:D;QuietSpace:N:Integer::10:0:100:0:20;BarcodeHeight:N:Integer::32:1:500:1:50
ColorAbsoluteDifference||aVINH|14||Image:I:Image;Image2:I:Image
ColorBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
ColorBurnBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
ColorClamp||aVIN|7||Image:I:Image;MinComponents:V:::0 0 0 0;MaxComponents:V:::1 1 1 1
ColorControls||aVINH|5||Image:I:Image;Saturation:N:Scalar::1:0::0:2:1;Brightness:N:Scalar::0:-1::-1:1:0;Contrast:N:Scalar::1:0::0.25:4:1
ColorCrossPolynomial||eVINH|7||Image:I:Image;RedCoefficients:V:::1 0 0 0 0 0 0 0 0 0:::::1 0 0 0 0 0 0 0 0 0;GreenCoefficients:V:::0 1 0 0 0 0 0 0 0 0:::::0 1 0 0 0 0 0 0 0 0;BlueCoefficients:V:::0 0 1 0 0 0 0 0 0 0:::::0 0 1 0 0 0 0 0 0 0
ColorCube||eVINH|5||Image:I:Image;CubeDimension:N:Count::2:2:128:::2;CubeData:D;Extrapolate:N:Boolean::0:0:1
ColorCubeWithColorSpace|Color Cube with ColorSpace|eVINH|7||Image:I:Image;CubeDimension:N:Count::2:2:128:::2;CubeData:D;Extrapolate:N;ColorSpace:NSObject
ColorCubesMixedWithMask||eVINH|11||Image:I:Image;MaskImage:I:Image;CubeDimension:N:Count::2:2:128:::2;Cube0Data:D::Cube 0 Data;Cube1Data:D::Cube 1 Data;ColorSpace:NSObject;Extrapolate:N:Boolean::0:0:1
ColorCurves||eVIN|11||Image:I:Image;CurvesData:D;CurvesDomain:V:::0 1;ColorSpace:NSObject
ColorDodgeBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
ColorInvert||eVINH|5||Image:I:Image
ColorMap||eVIN|6||Image:I:Image;GradientImage:I:Gradient
ColorMatrix||aVINH|5||Image:I:Image;RVector:V::Red Vector:1 0 0 0:::::1 0 0 0;GVector:V::Green Vector:0 1 0 0:::::0 1 0 0;BVector:V::Blue Vector:0 0 1 0:::::0 0 1 0;AVector:V::Alpha Vector:0 0 0 1:::::0 0 0 1;BiasVector:V:::0 0 0 0:::::0 0 0 0
ColorMonochrome||eVINH|5||Image:I:Image;Color:C:OpaqueColor::0.6 0.45 0.3 1;Intensity:N:Scalar::1:0::0:1:0
ColorPolynomial||aVINH|7||Image:I:Image;RedCoefficients:V:::0 1 0 0:::::0 1 0 0;GreenCoefficients:V:::0 1 0 0:::::0 1 0 0;BlueCoefficients:V:::0 1 0 0:::::0 1 0 0;AlphaCoefficients:V:::0 1 0 0:::::0 1 0 0
ColorPosterize||eVINH|6||Image:I:Image;Levels:N:Scalar::6:1::2:30:300
ColorThreshold||aVIN|14||Image:I:Image;Threshold:N:Scalar::0.5:::0:1
ColorThresholdOtsu||aVIN|14||Image:I:Image
ColumnAverage||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
ComicEffect||yV|9||Image:I:Image
ConstantColorGenerator|Constant Color|gVH|5||Color:C:Color::1 0 0 1
ConvertLabToRGB|Convert Lab to RGB|eVINH|16||Image:I:Image;Normalize:N:Boolean::0:0:1
ConvertRGBtoLab|Convert RGB to Lab|eVINH|16||Image:I:Image;Normalize:N:Boolean::0:0:1
Convolution3X3|3 by 3 Convolution|yVH|7||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
Convolution5X5|5 by 5 Convolution|yVH|7||Image:I:Image;Weights:V:::0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0:::::0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0;Bias:N:Scalar::0:::::0
Convolution7X7|7 by 7 Convolution|yVH|9||Image:I:Image;Weights:V:::0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0:::::0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0;Bias:N:Scalar::0:::::0
Convolution9Horizontal|Horizontal 9 Convolution|yVH|7||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
Convolution9Vertical|Vertical 9 Convolution|yVH|7||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
ConvolutionRGB3X3|3 by 3 RGB Convolution|yVH|15||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
ConvolutionRGB5X5|5 by 5 RGB Convolution|yVH|15||Image:I:Image;Weights:V:::0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0:::::0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0;Bias:N:Scalar::0:::::0
ConvolutionRGB7X7|7 by 7 RGB Convolution|yVH|15||Image:I:Image;Weights:V:::0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0:::::0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0;Bias:N:Scalar::0:::::0
ConvolutionRGB9Horizontal|Horizontal 9 RGB Convolution|yVH|15||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
ConvolutionRGB9Vertical|Vertical 9 RGB Convolution|yVH|15||Image:I:Image;Weights:V:::0 0 0 0 1 0 0 0 0:::::0 0 0 0 1 0 0 0 0;Bias:N:Scalar::0:::::0
CopyMachineTransition|Copy Machine|nVH|6||Image:I:Image;TargetImage:I:Image;Extent:V:Rectangle::0 0 300 300;Color:C:OpaqueColor::0.6 1 0.8 1;Time:N:Time::0:0:1:0:1:0;Angle:N:Angle::0:0::0:6.283185307:0;Width:N:Distance::200:0.1::0.1:500:200;Opacity:N:Scalar::1.3:0::0:3:1.3
CoreMLModelFilter|CoreML Model Filter|y|12||Image:I:Image;Model:MLModel;HeadIndex:N:Integer::0:0:10;SoftmaxNormalization:N:Boolean::0:0:1
Crop||mVH|5||Image:I:Image;Rectangle:V:Rectangle::-8.98847e+307 -8.98847e+307 1.79769e+308 1.79769e+308:::::-8.98847e+307 -8.98847e+307 1.79769e+308 1.79769e+308
Crystallize||yVH|9||Image:I:Image;Radius:N:Distance::20:1::1:100:1;Center:V:Position::150 150
DarkenBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
DepthBlurEffect||bVH|11||Image:I:Image;DisparityImage:I:Image;MatteImage:I:Image;HairImage:I:Image;GlassesImage:I:Image;GainMap:I:Image;Aperture:N:Scalar::0:0:22:1:22;LeftEyePositions:V:Position::-1 -1;RightEyePositions:V:Position::-1 -1;ChinPositions:V:Position::-1 -1;NosePositions:V:Position::-1 -1;FocusRect:V:Rectangle:Focus Rectangle::::::-8.98847e+307 -8.98847e+307 1.79769e+308 1.79769e+308;LumaNoiseScale:N:Scalar::0:0:0.1:0:0.1;ScaleFactor:N:Scalar::1:::0:1;CalibrationData:AVCameraCalibrationData;AuxDataMetadata:CGImageMetadataRef;Shape:S
DepthOfField|Depth of Field|yV|9||Image:I:Image;Point0:V:Position:Point 0:0 300;Point1:V:Position:Point 1:300 300;Saturation:N:Scalar::1.5:0::0:10;UnsharpMaskRadius:N:Scalar::2.5:0::0:10;UnsharpMaskIntensity:N:Scalar::0.5:0::0:10;Radius:N:Scalar::6:0::0:30
DepthToDisparity||aV|11||Image:I:Image
DifferenceBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
DiscBlur||bVH|9||Image:I:Image;Radius:N:Distance::8:0::0:100
DisintegrateWithMaskTransition|Disintegrate With Mask|nVH|6||Image:I:Image;TargetImage:I:Image;MaskImage:I:Image;Time:N:Time::0:0:1:0:1:0;ShadowRadius:N:Distance::8:0::0:50;ShadowDensity:N:Scalar::0.65:0:1:0:1:0;ShadowOffset:V:Offset::0 -10:::::0 0
DisparityToDepth||aV|11||Image:I:Image
DisplacementDistortion||dVH|9||Image:I:Image;DisplacementImage:I:Image;Scale:N:Distance::50:0::0:200:0
DissolveTransition|Dissolve|nVINH|6||Image:I:Image;TargetImage:I:Image;Time:N:Time::0:0:1:0:1:0
DistanceGradientFromRedMask||rV|18||Image:I:Image;MaximumDistance:N:Distance::10:0:1000:1:100
Dither||eVH|12||Image:I:Image;Intensity:N:Scalar::0.1:0:5:0:1:0
DivideBlendMode||oVIN|8||Image:I:Image;BackgroundImage:I:Image
DocumentEnhancer||eN|13||Image:I:Image;Amount:N:Scalar::1:0:10:0:2
DotScreen||hV|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::6:1::2:50;Sharpness:N:Scalar::0.7:0:1:0:1
Droste||dVH|9||Image:I:Image;InsetPoint0:V:Position:Inset Point 0:200 200;InsetPoint1:V:Position:Inset Point 1:400 400;Strands:N:Scalar::1:-10:10:-2:2;Periodicity:N:Scalar::1:1::1:5;Rotation:N:Angle::0:::0:6.283185307;Zoom:N:Scalar::1:0.01::0.01:5
EAN13BarcodeGenerator|EAN-13 Barcode Generator|g|27|outputCGImage|Message:D;QuietSpace:N:Integer::10:0:100:0:20;BarcodeHeight:N:Integer::32:1:500:1:50
EdgePreserveUpsampleFilter||mVINH|10||Image:I:Image;SmallImage:I:Image;SpatialSigma:N:Scalar::3:0:5;LumaSigma:N:Scalar::0.15:0:1
EdgeWork||yV|9||Image:I:Image;Radius:N:Distance::3:0::0:20
Edges||yVH|9||Image:I:Image;Intensity:N:Scalar::1:0::0:10:0
EightfoldReflectedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
ExclusionBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
ExposureAdjust||aVINHX|5||Image:I:Image;EV:N:Scalar::0:::-10:10:0
FalseColor||eVINH|5||Image:I:Image;Color0:C:Color:Color 0:0.3 0 0 1;Color1:C:Color:Color 1:1 0.9 0.8 1
FlashTransition|Flash|nVH|6||Image:I:Image;TargetImage:I:Image;Center:V:Position::150 150;Extent:V:Rectangle::0 0 300 300;Color:C:Color::1 0.8 0.6 1;Time:N:Time::0:0:1:0:1:0;MaxStriationRadius:N:Scalar:Maximum Striation Radius:2.58:0::0:10;StriationStrength:N:Scalar::0.5:0::0:3;StriationContrast:N:Scalar::1.375:0::0:5;FadeThreshold:N:Scalar::0.85:0:1:0:1
FourfoldReflectedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100;AcuteAngle:N:Angle::1.570796327:::-3.141592654:3.141592654:1.570796327
FourfoldRotatedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
FourfoldTranslatedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100;AcuteAngle:N:Angle::1.570796327:::-3.141592654:3.141592654:1.570796327
GaborGradients||yVH|13||Image:I:Image
GammaAdjust||aVINH|5||Image:I:Image;Power:N:Scalar::1:::0.25:4:1
GaussianBlur||bVH|6||Image:I:Image;Radius:N:Scalar::10:0::0:100:0
GaussianGradient||rVH|5||Center:V:Position::150 150;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 0;Radius:N:Distance::300:0::0:800
GlassDistortion||dVH|8||Image:I:Image;Texture:I:Image;Center:V:Position::150 150;Scale:N:Distance::200:0::0.01:500:0
GlassLozenge||dVH|9||Image:I:Image;Point0:V:Position:Point 0:150 150;Point1:V:Position:Point 1:350 150;Radius:N:Distance::100:0::0:1000:100;Refraction:N:Scalar::1.7:0::0:5:1
GlideReflectedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
Gloom||yVH|6||Image:I:Image;Radius:N:Distance::10:0::0:100:0;Intensity:N:Scalar::0.5:0::0:1:0
GuidedFilter||mVH|12||Image:I:Image;GuideImage:I:Image:A larger image to use as a guide.;Radius:N:Scalar::1:::1:10;Epsilon:N:Scalar::0.0001:::1e-09:0.1
HardLightBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
HatchedScreen||hV|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::6:1::2:50;Sharpness:N:Scalar::0.7:0:1:0:1
HeightFieldFromMask||yV|9||Image:I:Image;Radius:N:Distance::10:0::0:300:10
HexagonalPixellate|Hexagonal Pixelate|yVH|9||Image:I:Image;Center:V:Position::150 150;Scale:N:Distance::8:1::1:100:1
HighlightShadowAdjust|Highlight and Shadow Adjust|yVH|5||Image:I:Image;Radius:N:Scalar::0:0::0:10:0;ShadowAmount:N:Scalar::0:-1:1:-1:1:0;HighlightAmount:N:Scalar::1:0:1:0.3:1:1
HistogramDisplayFilter|Histogram Display|uV|8||Image:I:Image;Height:N:Scalar::100:1:200:1:100;HighLimit:N:Scalar::1:0:1:0:1;LowLimit:N:Scalar::0:0:1:0:1
HoleDistortion||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::150:0.01::0.01:1000:0.1
HueAdjust||aVINH|5||Image:I:Image;Angle:N:Angle::0:::-3.141592654:3.141592654:0
HueBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
HueSaturationValueGradient|Hue/Saturation/Value Gradient|rV|10||Value:N:Scalar::1:0::0:1;Radius:N:Distance::300:0::0:800;Softness:N:Scalar::1:0::0:1;Dither:N:Scalar::1:0::0:3;ColorSpace:NSObject
Interleaved2of5BarcodeGenerator|Interleaved 2 of 5 Barcode Generator|g|27|outputCGImage|Message:D;QuietSpace:N:Integer::10:0:100:0:20;BarcodeHeight:N:Integer::32:1:500:1:50
KMeans|KMeans|uVH|13||Image:I:Image;Extent:V:Rectangle::0 0 0 0;Means:I:Image;Count:N:Count::8:0:128:::0;Passes:N:Count::5:0:20:::0;Perceptual:N:Boolean::0:0:1
Kaleidoscope||tVH|9||Image:I:Image;Count:N:Scalar::6:1::1:64;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0
KeystoneCorrectionCombined|Combined Keystone Correction|mVH|13|outputTransform,outputRotationFilter|Image:I:Image;FocalLength:N:Scalar::28;TopLeft:V:Position;TopRight:V:Position;BottomRight:V:Position;BottomLeft:V:Position
KeystoneCorrectionHorizontal|Horizontal Keystone Correction|mVH|13|outputTransform,outputRotationFilter|Image:I:Image;FocalLength:N:Scalar::28;TopLeft:V:Position;TopRight:V:Position;BottomRight:V:Position;BottomLeft:V:Position
KeystoneCorrectionVertical|Vertical Keystone Correction|mVH|13|outputTransform,outputRotationFilter|Image:I:Image;FocalLength:N:Scalar::28;TopLeft:V:Position;TopRight:V:Position;BottomRight:V:Position;BottomLeft:V:Position
LabDeltaE|Lab ∆E|eVIN|11||Image:I:Image;Image2:I:Image
LanczosScaleTransform||mVH|6||Image:I:Image;Scale:N:Scalar::1:0::0.05:1.5:1;AspectRatio:N:Scalar::1:0::0.5:2:1
LenticularHaloGenerator|Lenticular Halo|gVH|9||Center:V:Position::150 150;Color:C:Color::1 0.9 0.8 1;HaloRadius:N:Distance::70:0::0:1000;HaloWidth:N:Distance::87:0::0:300;HaloOverlap:N:Scalar::0.77:0::0:1;StriationStrength:N:Scalar::0.5:0::0:3;StriationContrast:N:Scalar::1:0::0:5;Time:N:Scalar::0:0:1:0:1:0
LightTunnel|Light Tunnel Distortion|dVH|6||Image:I:Image;Center:V:Position::150 150;Rotation:N:Angle::0:::0:1.570796327:0;Radius:N:Distance::100:::1:500:0
LightenBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
LineOverlay||Vy|9||Image:I:Image;NRNoiseLevel:N:Scalar::0.07:0::0:0.1:0;NRSharpness:N:Scalar::0.71:0::0:2:0;EdgeIntensity:N:Scalar::1:0::0:200:0;Threshold:N:Scalar::0.1:0::0:1:0;Contrast:N:Scalar::50:0.25::0.25:200:1
LineScreen||hV|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::6:1::2:50;Sharpness:N:Scalar::0.7:0:1:0:1
LinearBurnBlendMode||oVIN|8||Image:I:Image;BackgroundImage:I:Image
LinearDodgeBlendMode||oVIN|8||Image:I:Image;BackgroundImage:I:Image
LinearGradient||rVH|5||Point0:V:Position:Point 0:0 0;Point1:V:Position:Point 1:200 200;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1
LinearLightBlendMode||oVIN|15||Image:I:Image;BackgroundImage:I:Image
LinearToSRGBToneCurve|Linear to sRGB Tone Curve|aVINH|7||Image:I:Image
LuminosityBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
MaskToAlpha|Mask to Alpha|eVIN|6||Image:I:Image
MaskedVariableBlur||bVH|8||Image:I:Image;Mask:I:Image;Radius:N:Scalar::5:0::0:10:0
MaximumComponent||eVINH|6||Image:I:Image
MaximumCompositing|Maximum|oVINH|5||Image:I:Image;BackgroundImage:I:Image
MaximumScaleTransform||mVH|18||Image:I:Image;Scale:N:Scalar::1:0::0.05:1.5:1;AspectRatio:N:Scalar::1:0::0.5:2:1
MedianFilter|Median|bVH|9||Image:I:Image
MeshGenerator||gVH|12||Width:N:Distance::1.5:0::1:10;Color:C:Color::1 1 1 1;Mesh:NSArray
MinimumComponent||eVINH|6||Image:I:Image
MinimumCompositing|Minimum|oVINH|5||Image:I:Image;BackgroundImage:I:Image
Mix||yVH|12||Image:I:Image;BackgroundImage:I:Image;Amount:N:Scalar::1:::0:1:1
ModTransition|Mod|nVH|6||Image:I:Image;TargetImage:I:Image;Center:V:Position::150 150;Time:N:Time::0:0:1:0:1:0;Angle:N:Angle::2:::-6.283185307:6.283185307:0;Radius:N:Distance::150:1::1:200;Compression:N:Distance::300:1::100:800
MorphologyGradient||bVH|11||Image:I:Image;Radius:N:Distance::5:0::0:50:0
MorphologyMaximum||bVH|11||Image:I:Image;Radius:N:Distance::0:::0:50:0
MorphologyMinimum||bVH|11||Image:I:Image;Radius:N:Distance::0:::0:50:0
MorphologyRectangleMaximum||bVH|13||Image:I:Image;Width:N:Integer::5:1::1:49:1;Height:N:Integer::5:1::1:49:1
MorphologyRectangleMinimum||bVH|13||Image:I:Image;Width:N:Integer::5:1::1:49:1;Height:N:Integer::5:1::1:49:1
MotionBlur||bVH|8.3||Image:I:Image;Radius:N:Distance::20:0::0:100:0;Angle:N:Angle::0:::-3.141592654:3.141592654:0
MultiplyBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
MultiplyCompositing|Multiply|oVINH|5||Image:I:Image;BackgroundImage:I:Image
NinePartStretched||dVH|10||Image:I:Image;Breakpoint0:V:Position::50 50;Breakpoint1:V:Position::150 150;GrowAmount:V:Offset::100 100
NinePartTiled||dVH|10||Image:I:Image;Breakpoint0:V:Position::50 50;Breakpoint1:V:Position::150 150;GrowAmount:V:Offset::100 100;FlipYTiles:N:Boolean::1:0:1
NoiseReduction||bVH|9||Image:I:Image;NoiseLevel:N:Scalar::0.02:0::0:0.1:0;Sharpness:N:Scalar::0.4:0::0:2:0
OpTile||tVH|9||Image:I:Image;Center:V:Position::150 150;Scale:N:Scalar::2.8:0::0.1:10:1;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::65:0::1:1000:65
OverlayBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
PDF417BarcodeGenerator||gV|9|outputCGImage|Message:D;MinWidth:N:Integer:::56:583:56:583;MaxWidth:N:Integer:::56:583:56:583;MinHeight:N:Integer:::13:283:13:283;MaxHeight:N:Integer:::13:283:13:283;DataColumns:N:Integer:::1:30:1:30;Rows:N:Integer:::3:90:3:90;PreferredAspectRatio:N::::0:9.223372037e+18:0:9.223372037e+18;CompactionMode:N:Integer:::0:3:0:3;CompactStyle:N:Boolean:::0:1:0:1;CorrectionLevel:N:Integer:::0:8:0:8;AlwaysSpecifyCompaction:N:Boolean:::0:1:0:1
PageCurlTransition|Page Curl|nVH|9||Image:I:Image;TargetImage:I:Image;BacksideImage:I:Image;ShadingImage:I:Image;Extent:V:Rectangle::0 0 300 300;Time:N:Time::0:0:1:0:1:0;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Radius:N:Distance::100:0.01::0.01:400
PageCurlWithShadowTransition|Page Curl With Shadow|nVH|9||Image:I:Image;TargetImage:I:Image;BacksideImage:I:Image;Extent:V:Rectangle::0 0 0 0;Time:N:Time::0:0:1:0:1:0;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Radius:N:Distance::100:0.01::0.01:400;ShadowSize:N:Distance::0.5:0:1:0:1;ShadowAmount:N:Distance::0.7:0:1:0:1;ShadowExtent:V:Rectangle::0 0 0 0
PaletteCentroid||eV|13||Image:I:Image;PaletteImage:I:Image;Perceptual:N:Boolean::0:0:1
Palettize||eV|13||Image:I:Image;PaletteImage:I:Image;Perceptual:N:Boolean::0:0:1
ParallelogramTile||tVH|9||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;AcuteAngle:N:Angle::1.570796327:::-3.141592654:3.141592654:1.570796327;Width:N:Distance::100:0::1:200:100
PersonSegmentation||Vy|15||Image:I:Image;QualityLevel:N:Integer::0:0:2:0:2
PerspectiveCorrection||mVH|8||Image:I:Image;TopLeft:V:Position::118 484;TopRight:V:Position::646 507;BottomRight:V:Position::548 140;BottomLeft:V:Position::155 153;Crop:N:Boolean::1:0:1
PerspectiveRotate||mVH|13|outputTransform|Image:I:Image;FocalLength:N:Scalar::28:::15:100;Pitch:N:Angle::0:::-0.5235987756:0.5235987756:0;Yaw:N:Angle::0:::-0.5235987756:0.5235987756:0;Roll:N:Angle::0:::-0.7853981634:0.7853981634:0
PerspectiveTile||tVH|6||Image:I:Image;TopLeft:V:Position::118 484;TopRight:V:Position::646 507;BottomRight:V:Position::548 140;BottomLeft:V:Position::155 153
PerspectiveTransform||mVH|6||Image:I:Image;TopLeft:V:Position::118 484;TopRight:V:Position::646 507;BottomRight:V:Position::548 140;BottomLeft:V:Position::155 153
PerspectiveTransformWithExtent|Perspective Transform with Extent|mVH|6||Image:I:Image;Extent:V:Rectangle::0 0 300 300;TopLeft:V:Position::118 484;TopRight:V:Position::646 507;BottomRight:V:Position::548 140;BottomLeft:V:Position::155 153
PhotoEffectChrome||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectFade||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectInstant||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectMono||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectNoir||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectProcess||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectTonal||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PhotoEffectTransfer||eVINHX|7||Image:I:Image;Extrapolate:N:Boolean::0:0:1
PinLightBlendMode||oVIN|8||Image:I:Image;BackgroundImage:I:Image
PinchDistortion||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::300:0::0:1000:0;Scale:N:Scalar::0.5:0::0:2:0
Pixellate|Pixelate|yVH|6||Image:I:Image;Center:V:Position::150 150;Scale:N:Distance::8:1::1:100
Pointillize||yVH|9||Image:I:Image;Radius:N:Distance::20:1::1:100:1;Center:V:Position::150 150
QRCodeGenerator||g|7|outputCGImage|Message:D;CorrectionLevel:S:::M
RadialGradient||rVH|5||Center:V:Position::150 150;Radius0:N:Distance:Radius 1:5:0::0:800;Radius1:N:Distance:Radius 2:100:0::0:800;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1
RandomGenerator||gV|6||
RippleTransition|Ripple|nVH|9||Image:I:Image;TargetImage:I:Image;ShadingImage:I:Image;Center:V:Position::150 150;Extent:V:Rectangle::0 0 300 300;Time:N:Time::0:0:1:0:1:0;Width:N:Distance::100:1::10:300;Scale:N:Scalar::50:-50::-50:50:0
RoundedQRCodeGenerator||g|19|outputCGImage|Message:D;CorrectionLevel:S:::M;Scale:N:Scalar::16:8:64:16:32;RoundedMarkers:N:Integer::1:0:2;RoundedData:N:Boolean::1:0:1;CenterSpaceSize:N:Scalar::0.25:0:0.3333333333:0.2:0.3333333333;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1
RoundedRectangleGenerator||gH|13||Extent:V:Rectangle::0 0 100 100;Radius:N:Distance::10:0::0:100;Smoothness:N:Distance::0:0:1:0:1;Color:C:Color::1 1 1 1
RoundedRectangleStrokeGenerator||gH|17||Extent:V:Rectangle::0 0 100 100;Radius:N:Distance::10:0::0:100;Smoothness:N:Distance::0:0:1:0:1;Color:C:Color::1 1 1 1;Width:N:Distance::10:0::0:100
RowAverage||uVH|9||Image:I:Image;Extent:V:Rectangle::0 0 0 0
SRGBToneCurveToLinear|sRGB Tone Curve to Linear|aVINH|7||Image:I:Image
SaliencyMapFilter||Vy|12||Image:I:Image
SampleNearest||yVH|12||Image:I:Image
SaturationBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
ScreenBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
SeimensStarGenerator|Siemens Star Generator|gVH|27||Center:V:Position::150 150;Radius:N:Distance::150:0::50:500;Count:N:Scalar::12:2::16:64;Angle:N:Angle::0:::0:6.283185307:0;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1
SepiaTone||eVINHX|5||Image:I:Image;Intensity:N:Scalar::1:0::0:1:0
ShadedMaterial||yVH|9||Image:I:Image;ShadingImage:I:Image;Scale:N:Distance::10:0::0.5:200
SharpenLuminance||sVH|6||Image:I:Image;Sharpness:N:Scalar::0.4:::0:2:0;Radius:N:Scalar::1.69:::0:20:0
SignedDistanceGradientFromRedMask||rV|19||Image:I:Image;MaximumDistance:N:Distance::10:0:1000:1:100
SixfoldReflectedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
SixfoldRotatedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
SmoothLinearGradient||rVH|6||Point0:V:Position:Point 0:0 0;Point1:V:Position:Point 1:200 200;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1
SobelGradients||yVH|17||Image:I:Image
SoftLightBlendMode||oVIN|5||Image:I:Image;BackgroundImage:I:Image
SourceAtopCompositing|Source Atop|oVINH|5||Image:I:Image;BackgroundImage:I:Image
SourceInCompositing|Source In|oVINH|5||Image:I:Image;BackgroundImage:I:Image
SourceOutCompositing|Source Out|oVINH|5||Image:I:Image;BackgroundImage:I:Image
SourceOverCompositing|Source Over|oVINH|5||Image:I:Image;BackgroundImage:I:Image
SpotColor||VHy|9||Image:I:Image;CenterColor1:C:Color:Center Color 1:0.0784 0.0627 0.0706 1;ReplacementColor1:C:Color:Replacement Color 1:0.4392 0.1922 0.1961 1;Closeness1:N:Scalar:Closeness 1:0.22:0::0:0.5;Contrast1:N:Scalar:Contrast 1:0.98:0::0:1;CenterColor2:C:Color:Center Color 2:0.5255 0.3059 0.3451 1;ReplacementColor2:C:Color:Replacement Color 2:0.9137 0.5608 0.5059 1;Closeness2:N:Scalar:Closeness 2:0.15:0::0:0.5;Contrast2:N:Scalar:Contrast 2:0.98:0::0:1;CenterColor3:C:Color:Center Color 3:0.9216 0.4549 0.3333 1;ReplacementColor3:C:Color:Replacement Color 3:0.9098 0.7529 0.6078 1;Closeness3:N:Scalar:Closeness 3:0.5:0::0:0.5;Contrast3:N:Scalar:Contrast 3:0.99:0::0:1
SpotLight||yVH|9||Image:I:Image;LightPosition:V:Position3::400 600 150;LightPointsAt:V:Position3::200 200 0;Brightness:N:Distance::3:0::0:10:1;Concentration:N:Scalar::0.1:0.001::0.001:1.5:20;Color:C:OpaqueColor::1 1 1 1
StarShineGenerator|Star Shine|gVH|6||Center:V:Position::150 150;Color:C:Color::1 0.8 0.6 1;Radius:N:Distance::50:0::0:300;CrossScale:N:Scalar::15:0::0:100:15;CrossAngle:N:Angle::0.6:::-3.141592654:3.141592654;CrossOpacity:N:Scalar::-2:-8::-8:0:-2;CrossWidth:N:Distance::2.5:0::0.5:10;Epsilon:N:Scalar::-2:-8::-8:0:-2
StraightenFilter|Straighten|mVH|5||Image:I:Image;Angle:N:Angle::0:::-3.141592654:3.141592654:0
StretchCrop||dVH|9||Image:I:Image;Size:V:Position::1280 720;CropAmount:N:Scalar::0.25:0:1:0:1;CenterStretchAmount:N:Scalar::0.25:0:1:0:1
StripesGenerator|Stripes|gVH|5||Center:V:Position::150 150;Color0:C:Color:Color 0:1 1 1 1;Color1:C:Color:Color 1:0 0 0 1;Width:N:Distance::80:::0:800;Sharpness:N:Scalar::1:0:1:0:1
SubtractBlendMode||oVIN|8||Image:I:Image;BackgroundImage:I:Image
SunbeamsGenerator|Sunbeams|gVH|9||Center:V:Position::150 150;Color:C:Color::1 0.5 0 1;SunRadius:N:Distance::40:0::0:800:40;MaxStriationRadius:N:Scalar:Maximum Striation Radius:2.58:0::0:10:2.58;StriationStrength:N:Scalar::0.5:0::0:3:0.5;StriationContrast:N:Scalar::1.375:0::0:5:1.375;Time:N:Scalar::0:0:1:0:1:0
SwipeTransition|Swipe|nVH|6||Image:I:Image;TargetImage:I:Image;Extent:V:Rectangle::0 0 300 300;Color:C:OpaqueColor::1 1 1 1;Time:N:Time::0:0:1:0:1:0;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::300:0.1::0.1:800;Opacity:N:Scalar::0:0::0:1:0
SystemToneMap||aVIHN|19||Image:I:Image;DisplayHeadroom:N:Scalar::1:1:32:1:8;PreferredDynamicRange:S
TemperatureAndTint|Temperature and Tint|aVINH|5||Image:I:Image;Neutral:V:Offset::6500 0:::::6500 0;TargetNeutral:V:Offset::6500 0:::::6500 0
TextImageGenerator||gV|11||Text:S;FontName:S:::HelveticaNeue;FontSize:N:Scalar::12:0::9:128;ScaleFactor:N:Scalar::1:0::1:4;Padding:N:Integer::0:0:200:0:50
Thermal||eVIN|10||Image:I:Image
ToneCurve||aVINH|5||Image:I:Image;Point0:V:Offset:Point 0:0 0:::::0 0;Point1:V:Offset:Point 1:0.25 0.25:::::0.25 0.25;Point2:V:Offset:Point 2:0.5 0.5:::::0.5 0.5;Point3:V:Offset:Point 3:0.75 0.75:::::0.75 0.75;Point4:V:Offset:Point 4:1 1:::::1 1;Extrapolate:N:Boolean::0:0:1
ToneMapHeadroom||aVIHN|18|outputValue:|Image:I:Image;SourceHeadroom:N:Scalar:::1:32:1:8;TargetHeadroom:N:Scalar::1:1:32:1:8
TorusLensDistortion||dVH|9||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::160:0::0:500:0;Width:N:Distance::80:0::0:200:0;Refraction:N:Scalar::1.7:0::0:5:1
TriangleKaleidoscope||tVH|6||Image:I:Image;Point:V:Position::150 150;Size:N:Scalar::700:::0:1000;Rotation:N:Angle::5.924285297:::0:6.283185307;Decay:N:Scalar::0.85:::0:1
TriangleTile||tVH|9||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200
TwelvefoldReflectedTile||tVH|6||Image:I:Image;Center:V:Position::150 150;Angle:N:Angle::0:::-3.141592654:3.141592654:0;Width:N:Distance::100:0::1:200:100
TwirlDistortion||dVH|5||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::300:0::0:500:300;Angle:N:Angle::3.141592654:::-12.56637061:12.56637061:0
UnsharpMask||sVH|6||Image:I:Image;Radius:N:Distance::2.5:0::0:100:0;Intensity:N:Scalar::0.5:0::0:1:0
Vibrance||aVHIN|5||Image:I:Image;Amount:N:Scalar::0:-1:1:-1:1:0
Vignette||eVIH|5||Image:I:Image;Intensity:N:Scalar::0:-1:1:-1:1:0;Radius:N:Scalar::1:0:2:0:2
VignetteEffect||eVIH|7||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::150:0::0:2000;Intensity:N:Scalar::1:-1:1:-1:1:0;Falloff:N:Scalar::0.5:0:1:0:1
VividLightBlendMode||oVIN|15||Image:I:Image;BackgroundImage:I:Image
VortexDistortion||dVH|6||Image:I:Image;Center:V:Position::150 150;Radius:N:Distance::300:0::0:800:0;Angle:N:Angle::56.54866776:::-94.24777961:94.24777961:0
WhitePointAdjust||aVINH|5||Image:I:Image;Color:C:Color::1 1 1 1:::::1 1 1 1
XRay|X-Ray|eVIN|10||Image:I:Image
ZoomBlur||bVH|8.3||Image:I:Image;Center:V:Position::150 150;Amount:N:Distance::20:::-200:200:0
"""#

/// "GaussianBlur" gives "Gaussian Blur".
private func spoken(_ name: String) -> String {
  var out = ""; let all = Array(name)
  for (i, c) in all.enumerated() { if i > 0, c.isUppercase, !all[i - 1].isUppercase || (i + 1 < all.count && all[i + 1].isLowercase) { out += " " }; out.append(c) }
  return out
}
private let letters: [Character: String] = [
  "b": "Blur", "a": "ColorAdjustment", "e": "ColorEffect", "o": "CompositeOperation", "d": "DistortionEffect", "g": "Generator", "m": "GeometryAdjustment", "r": "Gradient", "h": "HalftoneEffect", "u": "Reduction", "s": "Sharpen",
  "y": "Stylize", "t": "TileEffect", "n": "Transition", "V": "Video", "I": "Interlaced", "N": "NonSquarePixels", "H": "HighDynamicRange",
]
private let classes = ["N": "NSNumber", "I": "CIImage", "V": "CIVector", "C": "CIColor", "D": "NSData", "S": "NSString", "T": "NSValue"]

struct Facts {
  let name: String, categories: [String], since: String, outputs: [String], keys: [String], values: [String: [String: Any]]
  init(_ line: Substring) {
    let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init); name = parts[1].isEmpty ? spoken(parts[0]) : parts[1]
    categories = parts[2].compactMap { letters[$0].map { "CICategory" + $0 } } + ["CICategoryStillImage", "CICategoryBuiltIn"]; since = parts[3]; outputs = [kCIOutputImageKey] + parts[4].split(separator: ",").map(String.init)
    var keys: [String] = [], values: [String: [String: Any]] = [:]
    for text in parts[5].split(separator: ";") {
      let f = text.split(separator: ":", omittingEmptySubsequences: false).map(String.init), key = "input" + f[0]; keys.append(key)
      guard f.count > 1 else { continue }
      var all: [String: Any] = [kCIAttributeName: key, kCIAttributeClass: classes[f[1]] ?? f[1], kCIAttributeDisplayName: f.count > 3 && !f[3].isEmpty ? f[3] : spoken(f[0])]
      if f.count > 2, !f[2].isEmpty { all[kCIAttributeType] = "CIAttributeType" + f[2] }
      for (i, name) in [(4, kCIAttributeDefault), (5, kCIAttributeMin), (6, kCIAttributeMax), (7, kCIAttributeSliderMin), (8, kCIAttributeSliderMax), (9, kCIAttributeIdentity)] where i < f.count && !f[i].isEmpty {
        let numbers = f[i].split(separator: " ").compactMap { Double($0) }
        switch f[1] {
        case "N": if let n = numbers.first { all[name] = NSNumber(value: n) }
        case "V": all[name] = CIVector(values: numbers.map { CGFloat($0) })
        case "C": if numbers.count == 4 { all[name] = CIColor(red: numbers[0], green: numbers[1], blue: numbers[2], alpha: numbers[3]) }
        case "S": all[name] = f[i]
        default: break
        }
      }
      if f[1] == "T" { all[kCIAttributeDefault] = CGAffineTransform.identity; all[kCIAttributeIdentity] = CGAffineTransform.identity }
      values[key] = all
    }
    self.keys = keys; self.values = values
  }
}
/// By the filter's whole name
nonisolated(unsafe) let facts: [String: Facts] = Dictionary(uniqueKeysWithValues: table.split(separator: "\n").map { ("CI" + $0.prefix { $0 != "|" }, Facts($0)) })
func shownCategory(_ name: String) -> String { ["CICategoryBuiltIn": "Built-In", "CICategoryNonSquarePixels": "Non-Square Pixels"][name] ?? (letters.values.contains(String(name.dropFirst(10))) || name == "CICategoryStillImage" ? spoken(String(name.dropFirst(10))) : name) }
