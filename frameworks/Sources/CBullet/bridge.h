// The part of the Bullet physics engine that SceneKit needs, for Swift. Places are column-major matrices of 16 floats, vectors three floats.
#pragma once
#include <stdbool.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
#pragma clang assume_nonnull begin

typedef struct BulletWorld BulletWorld;
typedef struct BulletShape BulletShape;
typedef struct BulletBody BulletBody;
typedef struct BulletJoint BulletJoint;
typedef struct BulletVehicle BulletVehicle;

typedef struct {
  int kind;   // 0 stays, 1 moves by itself, 2 is moved by the app
  float mass, friction, restitution, rolling, damping, angularDamping, sweep, inertia[3], factor[3], angularFactor[3];
  bool ownInertia, gravity, rests;
  int64_t category, collides, tests;
} BulletBodySettings;

typedef struct {
  BulletBody *_Nullable a, *_Nullable b;
  float point[3], normal[3], depth, impulse, fraction;
} BulletContact;

// Shapes. A shape is copied into the bodies and shapes made with it, so it can be freed right after.
BulletShape *bulletBox(float x, float y, float z);
BulletShape *bulletSphere(float radius);
BulletShape *bulletCylinder(float radius, float height);
BulletShape *bulletCapsule(float radius, float height);
BulletShape *bulletCone(float radius, float height);
/// Everything below y = 0
BulletShape *bulletGround(void);
BulletShape *bulletHull(const float *points, int count);
BulletShape *bulletMesh(const float *points, int count, const int32_t *corners, int cornerCount);
BulletShape *bulletCompound(void);
void bulletCompoundAdd(BulletShape *compound, BulletShape *part, const float *place);
void bulletShapeFree(BulletShape *shape);

BulletWorld *bulletWorld(void);
void bulletWorldFree(BulletWorld *world);
void bulletGravity(BulletWorld *world, float x, float y, float z);
void bulletStep(BulletWorld *world, float seconds, float each);
/// What touches since the last step began. Each pair is there once.
int bulletContacts(BulletWorld *world, BulletContact *out, int most);
void bulletForget(BulletWorld *world);

BulletBody *bulletBody(BulletShape *shape, const float *place);
void bulletBodyFree(BulletBody *body);
void bulletBodySet(BulletBody *body, const BulletBodySettings *settings);
void bulletBodyAdd(BulletWorld *world, BulletBody *body);
void bulletBodyRemove(BulletBody *body);
/// Where the app wants it. `jump` puts a body there that moves by itself.
void bulletBodyPlace(BulletBody *body, const float *place, bool jump);
void bulletBodyWhere(BulletBody *body, float *place);
void bulletBodyVelocity(BulletBody *body, float *straight, float *turning);
void bulletBodySetVelocity(BulletBody *body, const float *_Nullable straight, const float *_Nullable turning);
void bulletBodyPush(BulletBody *body, const float *force, const float *_Nullable at, bool impulse);
void bulletBodyTwist(BulletBody *body, const float *torque, bool impulse);
void bulletBodyClear(BulletBody *body);
bool bulletBodyRests(BulletBody *body);
void bulletBodyRest(BulletBody *body, bool rests);

int bulletRay(BulletWorld *world, const float *from, const float *to, int64_t mask, bool all, BulletContact *out, int most);
int bulletSweep(BulletWorld *world, BulletShape *shape, const float *from, const float *to, int64_t mask, BulletContact *out, int most);
/// Without `b`, everything in the world that touches `a`.
int bulletTouch(BulletWorld *world, BulletBody *a, BulletBody *_Nullable b, int64_t mask, BulletContact *out, int most);

BulletJoint *bulletHinge(BulletBody *a, const float *axisA, const float *anchorA, BulletBody *_Nullable b, const float *_Nullable axisB, const float *_Nullable anchorB);
BulletJoint *bulletBall(BulletBody *a, const float *anchorA, BulletBody *_Nullable b, const float *_Nullable anchorB);
BulletJoint *bulletSlider(BulletBody *a, const float *axisA, const float *anchorA, BulletBody *_Nullable b, const float *_Nullable axisB, const float *_Nullable anchorB);
BulletJoint *bulletConeTwist(BulletBody *a, const float *frameA, BulletBody *_Nullable b, const float *_Nullable frameB);
void bulletSliderSet(BulletJoint *joint, float low, float high, float lowAngle, float highAngle, float speed, float force, float turnSpeed, float torque);
void bulletConeTwistSet(BulletJoint *joint, float swing1, float swing2, float twist);
/// A joint that allows each of the six ways to move (along x, y, z and around them) between `low` and `high`; where low is above high, freely.
BulletJoint *bulletSix(BulletBody *a, const float *frameA, BulletBody *b, const float *frameB, const float *low, const float *high);
/// Keeps two points between `least` and `most` apart.
BulletJoint *bulletDistance(BulletBody *a, const float *anchorA, BulletBody *b, const float *anchorB, float least, float most);
/// The two bodies of a joint pass through each other. To be said before the joint is added.
void bulletJointApart(BulletJoint *joint);
void bulletJointAdd(BulletWorld *world, BulletJoint *joint);
void bulletJointFree(BulletJoint *joint);

typedef struct { float connection[3], direction[3], axle[3], rest, radius, stiffness, compression, damping, travel, force, slip; } BulletWheel;
BulletVehicle *bulletVehicle(BulletWorld *world, BulletBody *chassis);
void bulletVehicleWheel(BulletVehicle *vehicle, const BulletWheel *wheel);
void bulletVehicleDrive(BulletVehicle *vehicle, int wheel, float engine, float brake, float steering);
void bulletVehicleWhere(BulletVehicle *vehicle, int wheel, float *place);
float bulletVehicleSpeed(BulletVehicle *vehicle);
void bulletVehicleFree(BulletVehicle *vehicle);

// SceneKit's shaders, as text and built. They fit if this processor has what they were built for.
const uint8_t *scn_shaders_source(void);
int64_t scn_shaders_source_size(void);
const uint8_t *scn_shaders_library(void);
int64_t scn_shaders_library_size(void);
bool scn_shaders_fit(void);

// Work on whole pictures, in rows that can run at the same time (pictures.cpp)
bool scn_pictures_fit(void);
// `sides` holds 6 * (side + 2) * (side + 2) pixels of four half floats.
void scn_sky_sides(const uint8_t *cube, int64_t stride, int64_t slice, int side, bool srgb, uint16_t *sides);
typedef struct {
  float back[16], intensity;
  const uint16_t *_Nullable sides;
  int side, width, height, samples;
  uint8_t *_Nullable out;
  int64_t stride, slice;   // between rows, and between the pictures of each sample
  bool half;               // four half floats a pixel, or else four bytes in sRGB
} ScnSky;
void scn_sky_rows(const ScnSky *sky, int first, int end);
typedef struct {
  const uint8_t *picture;  // half floats
  uint8_t *out;            // bytes in sRGB
  int64_t stride, outStride;
  int width, height, halfWidth, halfHeight, rounds, rowFloats;
  const float *_Nullable shares, *_Nullable parts;   // 64 for each round, for places that far away; and how much a round counts
  const int *_Nullable reach;
  float *_Nullable sides;  // rounds * halfHeight rows
  float threshold, strength, exposure, white, saturation, contrast;
  bool curve;
} ScnFinish;
void scn_bloom_rows(const ScnFinish *finish, int first, int end);    // of the half as large picture
void scn_finish_rows(const ScnFinish *finish, int first, int end);   // of the finished one, after all of the ones before

#pragma clang assume_nonnull end
#ifdef __cplusplus
}
#endif
