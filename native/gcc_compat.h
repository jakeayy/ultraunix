/* Force-included when building Intel MOC with modern GCC/Clang, whose
 * headers already provide __cpuidex and _xgetbv. Pull the system versions
 * in first, then rename MOC's own copies so they don't clash. */
#include <cpuid.h>
#include <immintrin.h>
#define __cpuidex moc_cpuidex
#define _xgetbv moc_xgetbv
