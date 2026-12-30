#import <ReplayKit/ReplayKit.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#include "Packet.hpp"
#include "Vision.hpp"

@interface SampleHandler : RPBroadcastSampleHandler
@end
@implementation SampleHandler {
    int channel;
    coach::Grid grid;
    double nextTime;
    Packet current;
    dispatch_source_t pulse;
}
- (void)sendCurrent {
    @synchronized(self){
        sockaddr_in a=localAddress();
        if(channel>=0)sendto(channel,&current,sizeof(current),MSG_DONTWAIT,(sockaddr*)&a,sizeof(a));
    }
}
- (void)broadcastStartedWithSetupInfo:(NSDictionary<NSString *,NSObject *> *)setupInfo {
    channel=socket(AF_INET,SOCK_DGRAM,0);
    pulse=dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,0,dispatch_get_global_queue(QOS_CLASS_UTILITY,0));
    dispatch_source_set_timer(pulse,DISPATCH_TIME_NOW,NSEC_PER_SEC/3,NSEC_PER_SEC/20);
    __weak SampleHandler *weakSelf=self;
    dispatch_source_set_event_handler(pulse,^{[weakSelf sendCurrent];});
    dispatch_resume(pulse);
}
- (void)broadcastPaused { @synchronized(self){current=Packet{};} }
- (void)broadcastResumed { nextTime=0; }
- (void)broadcastFinished {
    if(pulse)dispatch_source_cancel(pulse);
    @synchronized(self){
        current.state=2;[self sendCurrent];
        if(channel>=0)close(channel);
        channel=-1;
    }
}
- (void)processSampleBuffer:(CMSampleBufferRef)sample withType:(RPSampleBufferType)type {
    if(type!=RPSampleBufferTypeVideo)return;
    double now=NSProcessInfo.processInfo.systemUptime;
    if(!grid.size&&now<nextTime)return;
    nextTime=now+.10;
    CVPixelBufferRef pb=CMSampleBufferGetImageBuffer(sample);
    if(!pb||CVPixelBufferLockBaseAddress(pb,kCVPixelBufferLock_ReadOnly)!=kCVReturnSuccess)return;
    Packet msg;
    OSType fmt=CVPixelBufferGetPixelFormatType(pb);
    bool yuv=fmt==kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange||fmt==kCVPixelFormatType_420YpCbCr8BiPlanarFullRange;
    if(yuv||fmt==kCVPixelFormatType_32BGRA){
        auto pixels=yuv?CVPixelBufferGetBaseAddressOfPlane(pb,0):CVPixelBufferGetBaseAddress(pb);
        auto stride=yuv?CVPixelBufferGetBytesPerRowOfPlane(pb,0):CVPixelBufferGetBytesPerRow(pb);
        coach::Image image{(const uint8_t*)pixels,(int)CVPixelBufferGetWidth(pb),
            (int)CVPixelBufferGetHeight(pb),(int)stride,yuv?1:4};
        if(grid.find(image)){msg.cells=grid.read(image);msg.state=1;}
    }
    CVPixelBufferUnlockBaseAddress(pb,kCVPixelBufferLock_ReadOnly);
    @synchronized(self){current=msg;}
    [self sendCurrent];
}
@end
