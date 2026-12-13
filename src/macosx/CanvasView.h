
/**
 * OpenEmulator
 * Mac OS X Canvas View
 * (C) 2010-2011 by Marc S. Ressl (mressl@umich.edu)
 * Released under the GPL
 *
 * Controls a canvas view
 */

#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <Quartz/Quartz.h>

#import "Document.h"

#define DEVICE_KEYMAP_SIZE		256
#define DEVICE_MOUSE_BUTTONNUM	8

@interface CanvasView : NSOpenGLView
<NSTextInputClient>
{
    CADisplayLink *displayLink;
    CGLContextObj cglContextObj;
    
    NSSize canvasSize;
    BOOL needsReshape;
    
    int keyMap[DEVICE_KEYMAP_SIZE];
    int keyModifierFlags;
    int keyboardLEDs;
    BOOL capsLockNotSynchronized;
}

- (void)windowDidResize;
- (void)windowDidBecomeKey;
- (void)windowDidResignKey;

- (void)initOpenGL;
- (void)freeOpenGL;

- (void)startDisplayLink;
- (void)stopDisplayLink;
- (BOOL)displayLinkRunning;

- (BOOL)isDisplayCanvas;
- (BOOL)isPaperCanvas;
- (NSSize)defaultViewSize;
- (void)vsync;

- (NSSize)canvasSize;
- (NSSize)canvasPixelDensity;
- (NSSize)pageSize;
- (NSImage *)canvasImage:(NSRect)rect;

- (void)setKeyboardLEDs:(int)theKeyboardLEDs;
- (void)synchronizeKeyboardLEDs;

- (void)pasteString:(NSString *)text;
- (void)enterCanvasMouse;
- (void)exitCanvasMouse;

@end
