// Private. A linear constraint solver for Auto Layout: the simplex method of
// Badros, Borning and Stuckey's "The Cassowary Linear Arithmetic Constraint
// Solving Algorithm", without its incremental editing. A layout pass builds a
// solver, adds everything, and reads the answer.
//
// Priorities are strict: no amount of lower-priority error outweighs any
// higher-priority error, which is how Auto Layout behaves.
#pragma once
#include <stdbool.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct SIMSolver SIMSolver;
typedef struct { int32_t var; double coef; } SIMTerm;
typedef enum { SIM_LE = -1, SIM_EQ = 0, SIM_GE = 1 } SIMRelation;
SIMSolver *SIMSolverCreate(void);
void SIMSolverFree(SIMSolver *s);
int32_t SIMSolverNewVariable(SIMSolver *s);
/// Adds sum(terms) + constant REL 0. 1000 is required. Returns false, changing
/// nothing, when a required constraint can't hold with the ones before it.
bool SIMSolverAdd(SIMSolver *s, const SIMTerm *terms, int count, double constant, SIMRelation rel, double priority);
void SIMSolverSolve(SIMSolver *s);
double SIMSolverValue(const SIMSolver *s, int32_t var);
#ifdef __cplusplus
}
#endif
