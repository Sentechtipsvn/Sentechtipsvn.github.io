#include "QCQRBitmap.h"
#include "../Vendor/qr/qrcodegen.h"
#include <stdlib.h>
#include <string.h>

uint8_t *QCQRBitmap(const uint8_t *utf8,size_t length,size_t *side) {
    *side=0;
    if (!utf8 || !length || length>1200) return NULL;
    uint8_t eci[4],payload[1200],work[qrcodegen_BUFFER_LEN_MAX],qr[qrcodegen_BUFFER_LEN_MAX];
    struct qrcodegen_Segment segs[] = {qrcodegen_makeEci(26,eci),qrcodegen_makeBytes(utf8,length,payload)};
    if (!qrcodegen_encodeSegmentsAdvanced(segs,2,qrcodegen_Ecc_MEDIUM,1,40,qrcodegen_Mask_AUTO,false,work,qr)) return NULL;
    int modules=qrcodegen_getSize(qr),scale=600/(modules+8);
    size_t width=(size_t)(modules+8)*scale;
    uint8_t *pixels=malloc(width*width);
    if(!pixels)return NULL;
    memset(pixels,255,width*width);
    for(int y=0;y<modules;y++) {
        uint8_t *row=pixels+(y+4)*scale*width;
        for(int x=0;x<modules;x++)if(qrcodegen_getModule(qr,x,y))memset(row+(x+4)*scale,0,(size_t)scale);
        for(int j=1;j<scale;j++)memcpy(row+j*width,row,width);
    }
    *side=width;return pixels;
}
