// Finds faces with libfacedetection. build.sh makes libTapsimFaces.so from this, and Core Image opens it when an app asks for faces.
#include "libfacedetection/facedetectcnn.h"
#include <cstring>
#include <mutex>
#include <vector>

/// `out` gets 15 numbers for each face: how sure it is (0 to 100), x, y, width, height, and x and y of the eye on the left, the eye
/// on the right, the nose, and the left and right corner of the mouth. The pixels are blue, green, red; y grows downwards.
extern "C" __attribute__((visibility("default"))) int tapsim_faces(unsigned char *pixels, int width, int height, short *out, int most) {
  static std::mutex one;  // the network keeps its numbers in globals
  std::lock_guard<std::mutex> hold(one);
  std::vector<unsigned char> room(FACEDETECTION_RESULT_BUFFER_SIZE);
  int *found = facedetect_cnn(room.data(), pixels, width, height, width * 3);
  if (!found) return 0;
  int count = *found < most ? *found : most;
  for (int i = 0; i < count; i++) std::memcpy(out + 15 * i, reinterpret_cast<short *>(found + 1) + FACEDETECTION_RESULT_STRIDE_SHORTS * i, 15 * sizeof(short));
  return count;
}
