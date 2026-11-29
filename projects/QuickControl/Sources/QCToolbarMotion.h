#pragma once

typedef enum {
    QCMotionStill,
    QCMotionOnce,
    QCMotionLoop
} QCMotionMode;

static inline QCMotionMode QCVisibleMotion(QCMotionMode preference, int confirmedOn,
                                           int visible, int reducedMotion) {
    return confirmedOn && visible && !reducedMotion ? preference : QCMotionStill;
}

// An unchanged confirmed state must not restart a finished one-shot on polling.
static inline int QCMotionChanged(QCMotionMode previous,QCMotionMode next) {
    return previous!=next;
}
