#ifndef QC_QR_BITMAP_H
#define QC_QR_BITMAP_H
#include <stdint.h>
#include <stddef.h>
// Returns an owned grayscale square with a four-module quiet zone.
uint8_t *QCQRBitmap(const uint8_t *utf8,size_t length,size_t *side);
#endif
