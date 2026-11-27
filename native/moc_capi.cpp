// UltraUnix: Linux replacement for ULTRAKILL's MaskedOcclusionCullingNative.dll
//
// A thin C ABI over Intel's Masked Occlusion Culling library
// (https://github.com/GameTechDev/MaskedOcclusionCulling, Apache-2.0).
// The exported names and parameter lists mirror the P/Invoke declarations
// found in ULTRAKILL_Data/Managed/MaskedOcclusionCulling.dll.
//
// Build with native/build.sh.

#include "MaskedOcclusionCulling.h"

#include <string.h>

typedef MaskedOcclusionCulling MOC;

#define API extern "C" __attribute__((visibility("default")))

API MOC *MaskedOcclusionCulling_Create(MOC::Implementation simd)
{
    return MOC::Create(simd);
}

API MOC *MaskedOcclusionCulling_CreateWithAllocator(MOC::Implementation simd,
                                                    MOC::pfnAlignedAlloc alloc,
                                                    MOC::pfnAlignedFree free_)
{
    return MOC::Create(simd, alloc, free_);
}

API void MaskedOcclusionCulling_Destroy(MOC *moc)
{
    if (moc) MOC::Destroy(moc);
}

API void MaskedOcclusionCulling_SetResolution(MOC *moc, unsigned int w, unsigned int h)
{
    moc->SetResolution(w, h);
}

API void MaskedOcclusionCulling_GetResolution(MOC *moc, unsigned int *w, unsigned int *h)
{
    moc->GetResolution(*w, *h);
}

API void MaskedOcclusionCulling_ComputeBinWidthHeight(MOC *moc, unsigned int nBinsW, unsigned int nBinsH,
                                                      unsigned int *outW, unsigned int *outH)
{
    moc->ComputeBinWidthHeight(nBinsW, nBinsH, *outW, *outH);
}

API void MaskedOcclusionCulling_SetNearClipPlane(MOC *moc, float nearDist)
{
    moc->SetNearClipPlane(nearDist);
}

API float MaskedOcclusionCulling_GetNearClipPlane(MOC *moc)
{
    return moc->GetNearClipPlane();
}

API void MaskedOcclusionCulling_ClearBuffer(MOC *moc)
{
    moc->ClearBuffer();
}

API void MaskedOcclusionCulling_MergeBuffer(MOC *moc, MOC *other)
{
    moc->MergeBuffer(other);
}

API MOC::CullingResult MaskedOcclusionCulling_RenderTriangles(MOC *moc, const float *inVtx, const unsigned int *inTris,
                                                              int nTris, const float *modelToClip,
                                                              MOC::BackfaceWinding bf, MOC::ClipPlanes clip,
                                                              const MOC::VertexLayout *layout)
{
    return moc->RenderTriangles(inVtx, inTris, nTris, modelToClip, bf, clip, *layout);
}

API MOC::CullingResult MaskedOcclusionCulling_TestRect(MOC *moc, float xmin, float ymin, float xmax, float ymax, float wmin)
{
    return moc->TestRect(xmin, ymin, xmax, ymax, wmin);
}

API MOC::CullingResult MaskedOcclusionCulling_TestTriangles(MOC *moc, const float *inVtx, const unsigned int *inTris,
                                                            int nTris, const float *modelToClip,
                                                            MOC::BackfaceWinding bf, MOC::ClipPlanes clip,
                                                            const MOC::VertexLayout *layout)
{
    return moc->TestTriangles(inVtx, inTris, nTris, modelToClip, bf, clip, *layout);
}

// The managed side declares a CullingResult return value; the C++ method is
// void, so report VISIBLE.
API MOC::CullingResult MaskedOcclusionCulling_BinTriangles(MOC *moc, const float *inVtx, const unsigned int *inTris,
                                                           int nTris, MOC::TriList *triLists,
                                                           unsigned int nBinsW, unsigned int nBinsH,
                                                           const float *modelToClip, MOC::BackfaceWinding bf,
                                                           MOC::ClipPlanes clip, const MOC::VertexLayout *layout)
{
    moc->BinTriangles(inVtx, inTris, nTris, triLists, nBinsW, nBinsH, modelToClip, bf, clip, *layout);
    return MOC::VISIBLE;
}

API void MaskedOcclusionCulling_RenderTrilist(MOC *moc, const MOC::TriList *triList, const MOC::ScissorRect *scissor)
{
    moc->RenderTrilist(*triList, scissor);
}

API void MaskedOcclusionCulling_ComputePixelDepthBuffer(MOC *moc, float *depth, bool flipY)
{
    moc->ComputePixelDepthBuffer(depth, flipY);
}

API void MaskedOcclusionCulling_GetStatistics(MOC *moc, MOC::OcclusionCullingStatistics *out)
{
    *out = moc->GetStatistics();
}

API MOC::Implementation MaskedOcclusionCulling_GetImplementation(MOC *moc)
{
    return moc->GetImplementation();
}

API void MaskedOcclusionCulling_GetAllocFreeCallback(MOC *moc, MOC::pfnAlignedAlloc *alloc, MOC::pfnAlignedFree *free_)
{
    moc->GetAllocFreeCallback(*alloc, *free_);
}

API void MaskedOcclusionCulling_TransformVertices(const float *mtx, const float *inVtx, float *xfVtx,
                                                  unsigned int nVtx, const MOC::VertexLayout *layout)
{
    MOC::TransformVertices(mtx, inVtx, xfVtx, nVtx, *layout);
}

// Frame recorder is a debugging feature; it is compiled out here.
API bool MaskedOcclusionCulling_IsRecorderEnabled(void) { return false; }
API bool MaskedOcclusionCulling_RecorderStart(MOC *, const char *) { return false; }
API void MaskedOcclusionCulling_RecorderStop(MOC *) {}
API void MaskedOcclusionCulling_RecordRenderTriangles(MOC *, const float *, const unsigned int *, int, const float *,
                                                      MOC::ClipPlanes, MOC::BackfaceWinding,
                                                      const MOC::VertexLayout *, MOC::CullingResult) {}
