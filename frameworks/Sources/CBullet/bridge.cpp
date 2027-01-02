#include "bridge.h"
#include <btBulletDynamicsCommon.h>
#include <algorithm>
#include <map>
#include <memory>
#include <vector>

static btVector3 vec(const float *v) { return btVector3(v[0], v[1], v[2]); }
static void put(const btVector3 &v, float *o) { for (int i = 0; i < 3; i++) o[i] = v[i]; }
static btTransform frame(const float *m) { btTransform t; t.setFromOpenGLMatrix(m); return t; }

// A shape keeps everything it is made of alive.
struct Kept { std::shared_ptr<btCollisionShape> shape; std::vector<std::shared_ptr<void>> also; };
struct BulletShape { Kept kept; };
static BulletShape *make(btCollisionShape *s, float size) {
  if (size > 0) s->setMargin(btMin(0.04f, size * 0.05f));   // Bullet's edges are 0.04 thick, which is a lot for a small thing
  return new BulletShape{{std::shared_ptr<btCollisionShape>(s), {}}};
}
BulletShape *bulletBox(float x, float y, float z) { return make(new btBoxShape(btVector3(x / 2, y / 2, z / 2)), btMin(x, btMin(y, z))); }
BulletShape *bulletSphere(float r) { return make(new btSphereShape(r), 0); }
BulletShape *bulletCylinder(float r, float h) { return make(new btCylinderShape(btVector3(r, h / 2, r)), btMin(r, h)); }
BulletShape *bulletCapsule(float r, float h) { return make(new btCapsuleShape(r, btMax(h - 2 * r, 0.0f)), 0); }
BulletShape *bulletCone(float r, float h) { return make(new btConeShape(r, h), btMin(r, h)); }
BulletShape *bulletGround(void) { return make(new btStaticPlaneShape(btVector3(0, 1, 0), 0), 0); }
BulletShape *bulletHull(const float *p, int n) {
  auto s = new btConvexHullShape();
  btVector3 low(p[0], p[1], p[2]), high = low;
  for (int i = 0; i < n; i++) { btVector3 v = vec(p + 3 * i); low.setMin(v); high.setMax(v); s->addPoint(v, false); }
  s->recalcLocalAabb(); if (n > 60) s->optimizeConvexHull();
  btVector3 d = high - low; return make(s, btMax(btMin(d.x(), btMin(d.y(), d.z())), 0.001f));
}
BulletShape *bulletMesh(const float *p, int n, const int32_t *c, int cn) {
  auto mesh = std::make_shared<btTriangleMesh>();
  for (int i = 0; i + 2 < cn; i += 3) mesh->addTriangle(vec(p + 3 * c[i]), vec(p + 3 * c[i + 1]), vec(p + 3 * c[i + 2]));
  auto s = make(new btBvhTriangleMeshShape(mesh.get(), true), 0); s->kept.also.push_back(mesh); return s;
}
BulletShape *bulletCompound(void) { return make(new btCompoundShape(), 0); }
void bulletCompoundAdd(BulletShape *c, BulletShape *part, const float *place) {
  static_cast<btCompoundShape *>(c->kept.shape.get())->addChildShape(frame(place), part->kept.shape.get());
  c->kept.also.push_back(std::make_shared<Kept>(part->kept));
}
void bulletShapeFree(BulletShape *s) { delete s; }

struct BulletBody : btMotionState {
  Kept shape; std::unique_ptr<btRigidBody> body; BulletWorld *world = nullptr; BulletBodySettings settings{}; btTransform place;
  void getWorldTransform(btTransform &t) const override { t = place; }
  void setWorldTransform(const btTransform &t) override { place = t; }
};
static BulletBody *owner(const btCollisionObject *o) { return static_cast<BulletBody *>(o->getUserPointer()); }
static bool pushes(const BulletBody *a, const BulletBody *b) { return (a->settings.category & b->settings.collides) && (b->settings.category & a->settings.collides) && (a->settings.kind == 1 || b->settings.kind == 1); }
static bool tests(const BulletBody *a, const BulletBody *b) { return (a->settings.category & b->settings.tests) || (b->settings.category & a->settings.tests); }

struct Filter : btOverlapFilterCallback {
  bool needBroadphaseCollision(btBroadphaseProxy *a, btBroadphaseProxy *b) const override {
    auto x = owner(static_cast<btCollisionObject *>(a->m_clientObject)), y = owner(static_cast<btCollisionObject *>(b->m_clientObject)); return pushes(x, y) || tests(x, y);
  }
};
struct Dispatcher : btCollisionDispatcher {
  using btCollisionDispatcher::btCollisionDispatcher;
  bool needsResponse(const btCollisionObject *a, const btCollisionObject *b) override { return btCollisionDispatcher::needsResponse(a, b) && (!owner(a) || !owner(b) || pushes(owner(a), owner(b))); }
};
struct BulletJoint { std::unique_ptr<btTypedConstraint> joint; BulletWorld *world = nullptr; BulletBody *a, *b; bool apart = false; };
struct BulletWorld {
  btDefaultCollisionConfiguration configuration; Dispatcher dispatcher{&configuration}; btDbvtBroadphase broad; btSequentialImpulseConstraintSolver solver; Filter filter;
  btDiscreteDynamicsWorld world{&dispatcher, &broad, &solver, &configuration};
  std::vector<BulletBody *> bodies; std::vector<BulletJoint *> joints; std::vector<BulletVehicle *> vehicles;
  std::map<std::pair<BulletBody *, BulletBody *>, BulletContact> contacts;
};
struct BulletVehicle { BulletWorld *world; btRaycastVehicle::btVehicleTuning tuning; btDefaultVehicleRaycaster caster; btRaycastVehicle vehicle; BulletVehicle(BulletWorld *w, BulletBody *c) : world(w), caster(&w->world), vehicle(tuning, c->body.get(), &caster) {} };

static void note(BulletContact &c, const btManifoldPoint &p) {
  put(p.getPositionWorldOnB(), c.point); put(p.m_normalWorldOnB, c.normal); c.depth = btMax(-p.getDistance(), 0.0f); c.impulse = p.getAppliedImpulse(); c.fraction = 0;
}
static void ticked(btDynamicsWorld *w, btScalar) {
  auto me = static_cast<BulletWorld *>(w->getWorldUserInfo());
  for (int i = 0; i < me->dispatcher.getNumManifolds(); i++) {
    auto m = me->dispatcher.getManifoldByIndexInternal(i); auto a = owner(m->getBody0()), b = owner(m->getBody1()); if (!a || !b || !tests(a, b)) continue;
    int best = -1; for (int j = 0; j < m->getNumContacts(); j++) if (m->getContactPoint(j).getDistance() <= 0.001f && (best < 0 || m->getContactPoint(j).getDistance() < m->getContactPoint(best).getDistance())) best = j;
    if (best < 0) continue;
    BulletContact c{a, b, {}, {}, 0, 0, 0}; note(c, m->getContactPoint(best));
    auto key = a < b ? std::make_pair(a, b) : std::make_pair(b, a); auto old = me->contacts.find(key);
    if (old == me->contacts.end() || old->second.impulse < c.impulse) me->contacts[key] = c;
  }
}
BulletWorld *bulletWorld(void) {
  auto w = new BulletWorld(); w->world.getPairCache()->setOverlapFilterCallback(&w->filter); w->world.setInternalTickCallback(ticked, w); w->world.setGravity(btVector3(0, -9.8f, 0)); return w;
}
void bulletWorldFree(BulletWorld *w) {
  while (!w->vehicles.empty()) bulletVehicleFree(w->vehicles.back());
  for (auto j : w->joints) { w->world.removeConstraint(j->joint.get()); j->world = nullptr; }
  w->joints.clear();
  while (!w->bodies.empty()) bulletBodyRemove(w->bodies.back());
  delete w;
}
void bulletGravity(BulletWorld *w, float x, float y, float z) {
  w->world.setGravity(btVector3(x, y, z)); for (auto b : w->bodies) if (!b->settings.gravity) b->body->setGravity(btVector3(0, 0, 0)); else if (b->settings.kind == 1) b->body->activate();
}
void bulletStep(BulletWorld *w, float seconds, float each) { w->contacts.clear(); each = each > 0 ? each : 1.0f / 60; w->world.stepSimulation(seconds, btMin(int(seconds / each) + 2, 240), each); }
int bulletContacts(BulletWorld *w, BulletContact *out, int most) { int n = 0; for (auto &c : w->contacts) { if (n == most) break; out[n++] = c.second; } return n; }
void bulletForget(BulletWorld *w) { w->contacts.clear(); }

BulletBody *bulletBody(BulletShape *shape, const float *place) {
  auto b = new BulletBody(); b->shape = shape->kept; b->place = frame(place);
  b->body.reset(new btRigidBody(btRigidBody::btRigidBodyConstructionInfo(0, b, b->shape.shape.get()))); b->body->setUserPointer(b); return b;
}
void bulletBodyRemove(BulletBody *b) {
  auto w = b->world; if (!w) return;
  for (auto j : w->joints) if (j->a == b || j->b == b) { w->world.removeConstraint(j->joint.get()); }
  for (size_t i = w->joints.size(); i-- > 0;) if (w->joints[i]->a == b || w->joints[i]->b == b) { w->joints[i]->world = nullptr; w->joints.erase(w->joints.begin() + i); }
  w->world.removeRigidBody(b->body.get()); w->bodies.erase(std::find(w->bodies.begin(), w->bodies.end(), b)); b->world = nullptr;
  for (auto i = w->contacts.begin(); i != w->contacts.end();) i = i->first.first == b || i->first.second == b ? w->contacts.erase(i) : std::next(i);
}
void bulletBodyFree(BulletBody *b) { bulletBodyRemove(b); delete b; }
void bulletBodyAdd(BulletWorld *w, BulletBody *b) {
  if (b->world == w) return; if (b->world) bulletBodyRemove(b);
  w->world.addRigidBody(b->body.get(), 1, 1); w->bodies.push_back(b); b->world = w; if (!b->settings.gravity) b->body->setGravity(btVector3(0, 0, 0));
}
void bulletBodySet(BulletBody *b, const BulletBodySettings *s) {
  auto w = b->world; auto &r = *b->body; bool again = w && (s->kind != b->settings.kind || s->category != b->settings.category || s->collides != b->settings.collides || s->tests != b->settings.tests || s->gravity != b->settings.gravity || s->mass != b->settings.mass);
  std::vector<BulletJoint *> joints; if (again) { for (auto j : w->joints) if (j->a == b || j->b == b) joints.push_back(j); bulletBodyRemove(b); }
  b->settings = *s;
  btVector3 inertia(0, 0, 0); float mass = s->kind == 1 ? btMax(s->mass, 1e-6f) : 0;
  if (mass > 0) { if (s->ownInertia) inertia = vec(s->inertia); else if (b->shape.shape->getShapeType() != TRIANGLE_MESH_SHAPE_PROXYTYPE && b->shape.shape->getShapeType() != STATIC_PLANE_PROXYTYPE) b->shape.shape->calculateLocalInertia(mass, inertia); }
  r.setMassProps(mass, inertia); r.updateInertiaTensor();
  int flags = r.getCollisionFlags() & ~(btCollisionObject::CF_KINEMATIC_OBJECT | btCollisionObject::CF_STATIC_OBJECT);
  r.setCollisionFlags(flags | (s->kind == 0 ? btCollisionObject::CF_STATIC_OBJECT : s->kind == 2 ? btCollisionObject::CF_KINEMATIC_OBJECT : 0));
  r.setFriction(s->friction); r.setRestitution(s->restitution); r.setRollingFriction(s->rolling); r.setDamping(s->damping, s->angularDamping);
  r.setLinearFactor(vec(s->factor)); r.setAngularFactor(vec(s->angularFactor)); r.setCcdMotionThreshold(s->sweep);
  if (s->sweep > 0) { btVector3 c; btScalar radius; b->shape.shape->getBoundingSphere(c, radius); r.setCcdSweptSphereRadius(radius / 2); }
  r.forceActivationState(s->kind == 2 || (s->kind == 1 && !s->rests) ? DISABLE_DEACTIVATION : ACTIVE_TAG); r.setDeactivationTime(0);
  if (again) { bulletBodyAdd(w, b); for (auto j : joints) bulletJointAdd(w, j); }
}
void bulletBodyPlace(BulletBody *b, const float *m, bool jump) {
  b->place = frame(m); if (b->settings.kind == 2 && !jump) return;   // Bullet asks for it, and learns the speed from the change
  b->body->setWorldTransform(b->place); b->body->setInterpolationWorldTransform(b->place); if (b->settings.kind == 1) b->body->activate(true);
}
void bulletBodyWhere(BulletBody *b, float *m) { b->place.getOpenGLMatrix(m); }
void bulletBodyVelocity(BulletBody *b, float *s, float *t) { put(b->body->getLinearVelocity(), s); put(b->body->getAngularVelocity(), t); }
void bulletBodySetVelocity(BulletBody *b, const float *s, const float *t) { if (s) b->body->setLinearVelocity(vec(s)); if (t) b->body->setAngularVelocity(vec(t)); if (b->settings.kind == 1) b->body->activate(true); }
void bulletBodyPush(BulletBody *b, const float *f, const float *at, bool impulse) {
  b->body->activate(true); btVector3 p = at ? vec(at) : btVector3(0, 0, 0); if (impulse) b->body->applyImpulse(vec(f), p); else b->body->applyForce(vec(f), p);
}
void bulletBodyTwist(BulletBody *b, const float *t, bool impulse) { b->body->activate(true); if (impulse) b->body->applyTorqueImpulse(vec(t)); else b->body->applyTorque(vec(t)); }
void bulletBodyClear(BulletBody *b) { b->body->clearForces(); }
bool bulletBodyRests(BulletBody *b) { return !b->body->isActive(); }
void bulletBodyRest(BulletBody *b, bool rests) { if (!rests) b->body->activate(true); else if (b->settings.rests) b->body->forceActivationState(ISLAND_SLEEPING); }

int bulletRay(BulletWorld *w, const float *from, const float *to, int64_t mask, bool all, BulletContact *out, int most) {
  struct Found : btCollisionWorld::AllHitsRayResultCallback {
    int64_t mask; Found(const btVector3 &a, const btVector3 &b, int64_t m) : AllHitsRayResultCallback(a, b), mask(m) { m_collisionFilterMask = -1; m_collisionFilterGroup = -1; }
    bool needsCollision(btBroadphaseProxy *p) const override { return owner(static_cast<btCollisionObject *>(p->m_clientObject))->settings.category & mask; }
  } found(vec(from), vec(to), mask);
  w->world.updateAabbs(); w->world.rayTest(vec(from), vec(to), found); std::vector<int> order; for (int i = 0; i < found.m_collisionObjects.size(); i++) order.push_back(i);
  std::sort(order.begin(), order.end(), [&](int a, int b) { return found.m_hitFractions[a] < found.m_hitFractions[b]; }); int n = 0;
  for (int i : order) { if (n == most || (n == 1 && !all)) break; if (n && out[n - 1].a == owner(found.m_collisionObjects[i]) && found.m_hitFractions[i] - out[n - 1].fraction < 1e-5f) continue;   // where two triangles meet
    BulletContact c{owner(found.m_collisionObjects[i]), nullptr, {}, {}, 0, 0, found.m_hitFractions[i]}; put(found.m_hitPointWorld[i], c.point); put(found.m_hitNormalWorld[i], c.normal); out[n++] = c; }
  return n;
}
int bulletSweep(BulletWorld *w, BulletShape *shape, const float *from, const float *to, int64_t mask, BulletContact *out, int most) {
  auto convex = shape->kept.shape.get(); btTransform inner = btTransform::getIdentity();
  if (convex->isCompound()) { auto c = static_cast<btCompoundShape *>(convex); if (!c->getNumChildShapes()) return 0; inner = c->getChildTransform(0); convex = c->getChildShape(0); }
  if (!convex->isConvex()) return 0;
  struct Found : btCollisionWorld::ConvexResultCallback {
    int64_t mask; BulletContact *out; int n = 0, most;
    bool needsCollision(btBroadphaseProxy *p) const override { return owner(static_cast<btCollisionObject *>(p->m_clientObject))->settings.category & mask; }
    btScalar addSingleResult(btCollisionWorld::LocalConvexResult &r, bool world) override {
      if (n < most) { BulletContact c{owner(r.m_hitCollisionObject), nullptr, {}, {}, 0, 0, r.m_hitFraction}; put(r.m_hitPointLocal, c.point); put(world ? r.m_hitNormalLocal : r.m_hitCollisionObject->getWorldTransform().getBasis() * r.m_hitNormalLocal, c.normal); out[n++] = c; }
      return 1;
    }
  } found; found.mask = mask; found.out = out; found.most = most;
  w->world.updateAabbs(); w->world.convexSweepTest(static_cast<btConvexShape *>(convex), frame(from) * inner, frame(to) * inner, found);
  std::sort(out, out + found.n, [](const BulletContact &a, const BulletContact &b) { return a.fraction < b.fraction; }); return found.n;
}
int bulletTouch(BulletWorld *w, BulletBody *a, BulletBody *b, int64_t mask, BulletContact *out, int most) {
  struct Found : btCollisionWorld::ContactResultCallback {
    BulletBody *a; int64_t mask; std::map<BulletBody *, BulletContact> all;
    bool needsCollision(btBroadphaseProxy *p) const override { return owner(static_cast<btCollisionObject *>(p->m_clientObject))->settings.category & mask; }
    btScalar addSingleResult(btManifoldPoint &p, const btCollisionObjectWrapper *x, int, int, const btCollisionObjectWrapper *y, int, int) override {
      if (p.getDistance() > 0.005f) return 0; auto one = owner(x->getCollisionObject()), two = owner(y->getCollisionObject()), other = one == a ? two : one; auto old = all.find(other);
      if (old == all.end() || old->second.depth < -p.getDistance()) { BulletContact c{one, two, {}, {}, 0, 0, 0}; note(c, p); all[other] = c; } return 0;
    }
  } found; found.a = a; found.mask = mask; found.m_closestDistanceThreshold = 0.005f;   // things that lie on each other are a little apart
  int before = a->body->getActivationState(); a->body->forceActivationState(DISABLE_DEACTIVATION);   // two bodies at rest aren't looked at
  a->body->setWorldTransform(a->place); if (b) { b->body->setWorldTransform(b->place); w->world.contactPairTest(a->body.get(), b->body.get(), found); } else { w->world.updateAabbs(); w->world.contactTest(a->body.get(), found); }
  a->body->forceActivationState(before);
  int n = 0; for (auto &c : found.all) if (n < most) out[n++] = c.second; return n;
}

static btTransform along(const float *axis, const float *anchor, int which) {   // a frame whose x (0) or z (2) goes along the axis
  btVector3 d = vec(axis).normalized(), p, q; btPlaneSpace1(d, p, q); btMatrix3x3 m;
  if (which == 0) m.setValue(d.x(), p.x(), q.x(), d.y(), p.y(), q.y(), d.z(), p.z(), q.z()); else m.setValue(p.x(), q.x(), d.x(), p.y(), q.y(), d.y(), p.z(), q.z(), d.z());
  return btTransform(m, vec(anchor));
}
BulletJoint *bulletHinge(BulletBody *a, const float *xa, const float *pa, BulletBody *b, const float *xb, const float *pb) {
  auto j = new BulletJoint(); j->a = a; j->b = b;
  if (b) j->joint.reset(new btHingeConstraint(*a->body, *b->body, along(xa, pa, 2), along(xb, pb, 2))); else j->joint.reset(new btHingeConstraint(*a->body, along(xa, pa, 2))); return j;
}
BulletJoint *bulletBall(BulletBody *a, const float *pa, BulletBody *b, const float *pb) {
  auto j = new BulletJoint(); j->a = a; j->b = b; if (b) j->joint.reset(new btPoint2PointConstraint(*a->body, *b->body, vec(pa), vec(pb))); else j->joint.reset(new btPoint2PointConstraint(*a->body, vec(pa))); return j;
}
BulletJoint *bulletSlider(BulletBody *a, const float *xa, const float *pa, BulletBody *b, const float *xb, const float *pb) {
  auto j = new BulletJoint(); j->a = a; j->b = b;
  if (b) j->joint.reset(new btSliderConstraint(*a->body, *b->body, along(xa, pa, 0), along(xb, pb, 0), true)); else j->joint.reset(new btSliderConstraint(*a->body, along(xa, pa, 0), true)); return j;
}
BulletJoint *bulletConeTwist(BulletBody *a, const float *fa, BulletBody *b, const float *fb) {
  auto j = new BulletJoint(); j->a = a; j->b = b; if (b) j->joint.reset(new btConeTwistConstraint(*a->body, *b->body, frame(fa), frame(fb))); else j->joint.reset(new btConeTwistConstraint(*a->body, frame(fa))); return j;
}
void bulletSliderSet(BulletJoint *j, float low, float high, float lowAngle, float highAngle, float speed, float force, float turnSpeed, float torque) {
  auto s = static_cast<btSliderConstraint *>(j->joint.get()); s->setLowerLinLimit(low); s->setUpperLinLimit(high); s->setLowerAngLimit(lowAngle); s->setUpperAngLimit(highAngle);
  s->setPoweredLinMotor(force > 0); s->setTargetLinMotorVelocity(speed); s->setMaxLinMotorForce(force); s->setPoweredAngMotor(torque > 0); s->setTargetAngMotorVelocity(turnSpeed); s->setMaxAngMotorForce(torque);
}
void bulletConeTwistSet(BulletJoint *j, float a, float b, float t) { static_cast<btConeTwistConstraint *>(j->joint.get())->setLimit(a, b, t); }
BulletJoint *bulletSix(BulletBody *a, const float *fa, BulletBody *b, const float *fb, const float *low, const float *high) {
  auto j = new BulletJoint(); j->a = a; j->b = b; auto six = new btGeneric6DofSpring2Constraint(*a->body, *b->body, frame(fa), frame(fb), RO_XYZ); j->joint.reset(six);
  // Bullet turns the other way around: what goes from low to high around an axis of a is from -high to -low there.
  for (int i = 0; i < 6; i++) if (low[i] > high[i]) six->setLimit(i, 1, -1); else if (i < 3) six->setLimit(i, low[i], high[i]); else six->setLimit(i, -high[i], -low[i]);
  return j;
}
namespace {
/// One row that pulls or pushes along the line between the points, only while they are too far apart or too near.
struct Distance : btTypedConstraint {
  btVector3 pa, pb; float least, most;
  Distance(btRigidBody &a, btRigidBody &b, btVector3 pa, btVector3 pb, float least, float most) : btTypedConstraint(D6_CONSTRAINT_TYPE, a, b), pa(pa), pb(pb), least(least), most(most) {}
  btScalar now() const { return (m_rbB.getCenterOfMassTransform() * pb - m_rbA.getCenterOfMassTransform() * pa).length(); }
  void getInfo1(btConstraintInfo1 *i) override { auto d = now(); i->m_numConstraintRows = d > 1e-6f && (least == most || d > most || d < least) ? 1 : 0; i->nub = 0; }
  void getInfo2(btConstraintInfo2 *i) override {
    auto &ta = m_rbA.getCenterOfMassTransform(), &tb = m_rbB.getCenterOfMassTransform(); btVector3 ra = ta.getBasis() * pa, rb = tb.getBasis() * pb, n = tb.getOrigin() + rb - ta.getOrigin() - ra; btScalar d = n.length(); n /= d;
    btVector3 xa = ra.cross(n), xb = -rb.cross(n);
    for (int k = 0; k < 3; k++) { i->m_J1linearAxis[k] = n[k]; i->m_J1angularAxis[k] = xa[k]; i->m_J2linearAxis[k] = -n[k]; i->m_J2angularAxis[k] = xb[k]; }
    i->m_constraintError[0] = i->fps * i->erp * (d - (d > most ? most : least)); i->cfm[0] = 0; i->m_lowerLimit[0] = least == most || d < least ? -SIMD_INFINITY : 0; i->m_upperLimit[0] = least == most || d > most ? SIMD_INFINITY : 0;
  }
  void setParam(int, btScalar, int) override {}
  btScalar getParam(int, int) const override { return 0; }
};
}
BulletJoint *bulletDistance(BulletBody *a, const float *pa, BulletBody *b, const float *pb, float least, float most) { auto j = new BulletJoint(); j->a = a; j->b = b; j->joint.reset(new Distance(*a->body, *b->body, vec(pa), vec(pb), least, most)); return j; }
void bulletJointApart(BulletJoint *j) { j->apart = true; }
void bulletJointAdd(BulletWorld *w, BulletJoint *j) { if (j->world) return; w->world.addConstraint(j->joint.get(), j->apart); w->joints.push_back(j); j->world = w; if (j->a) j->a->body->activate(true); if (j->b) j->b->body->activate(true); }
void bulletJointFree(BulletJoint *j) { if (auto w = j->world) { w->world.removeConstraint(j->joint.get()); w->joints.erase(std::find(w->joints.begin(), w->joints.end(), j)); if (j->a) j->a->body->activate(true); if (j->b) j->b->body->activate(true); } delete j; }

BulletVehicle *bulletVehicle(BulletWorld *w, BulletBody *c) { auto v = new BulletVehicle(w, c); c->body->setActivationState(DISABLE_DEACTIVATION); v->vehicle.setCoordinateSystem(0, 1, 2); w->world.addAction(&v->vehicle); w->vehicles.push_back(v); return v; }
void bulletVehicleWheel(BulletVehicle *v, const BulletWheel *w) {
  auto t = v->tuning; t.m_suspensionStiffness = w->stiffness; t.m_suspensionCompression = w->compression; t.m_suspensionDamping = w->damping; t.m_maxSuspensionTravelCm = w->travel; t.m_maxSuspensionForce = w->force; t.m_frictionSlip = w->slip;
  v->vehicle.addWheel(vec(w->connection), vec(w->direction), vec(w->axle), w->rest, w->radius, t, false);
}
void bulletVehicleDrive(BulletVehicle *v, int i, float engine, float brake, float steer) { v->vehicle.applyEngineForce(engine, i); v->vehicle.setBrake(brake, i); v->vehicle.setSteeringValue(steer, i); }
void bulletVehicleWhere(BulletVehicle *v, int i, float *m) { v->vehicle.updateWheelTransform(i, true); v->vehicle.getWheelTransformWS(i).getOpenGLMatrix(m); }
float bulletVehicleSpeed(BulletVehicle *v) { return v->vehicle.getCurrentSpeedKmHour(); }
void bulletVehicleFree(BulletVehicle *v) { auto w = v->world; w->world.removeAction(&v->vehicle); w->vehicles.erase(std::find(w->vehicles.begin(), w->vehicles.end(), v)); delete v; }
