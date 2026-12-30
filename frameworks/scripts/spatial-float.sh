#!/bin/bash
# Makes Spatial's types for Float from those for Double. Run it after a change in Sources/Spatial/Shapes.swift.
cd "$(dirname "$0")/../Sources/Spatial"
{ echo '// Made from Shapes.swift by scripts/spatial-float.sh.'; grep -v '^@_exported\|^// Points, sizes' Shapes.swift | perl -pe '
  s/\bstruct (Axis3D|Dimension3DSet)\b/struct Same$1/; s/\b(Angle2D|Point3D|Vector3D|Size3D|Rect3D|RotationAxis3D|EulerAngles|Rotation3D|AffineTransform3D|ProjectiveTransform3D|Pose3D|ScaledPose3D|Ray3D|SphericalCoordinates3D|AxisWithFactors|Primitive3D|Translatable3D|Rotatable3D|Scalable3D|Shearable3D|Volumetric)\b/$1Float/g;
  s/\bDouble\b/Float/g; s/simd_double/simd_float/g; s/simd_quatd/simd_quatf/g; s/\bThree\b/ThreeFloat/g; s/1e-6/1e-4/; s/\bfunc (cos|sin|tan)\(_ a/func $1(_ a/' |
  perl -0pe 's/public struct SameAxis3D.*?\n  var signs.*?\n//s; s/public struct SameDimension3DSet[^\n]*\n//s'; } | sed "s/\([a-z]\)\.signs\b/\1.signsFloat/g" > ShapesFloat.swift
