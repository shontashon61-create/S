#import <UIKit/UIKit.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <ReplayKit/ReplayKit.h>
#include "Chess.hpp"
#include "Packet.hpp"

static UIColor *ink(){return [UIColor colorWithRed:.064 green:.093 blue:.11 alpha:1];}
static UIColor *mint(){return [UIColor colorWithRed:.63 green:.95 blue:.71 alpha:1];}
static UILabel *label(NSString *text,CGFloat size,UIFontWeight weight,UIColor *color){
    UILabel *v=[UILabel new];v.text=text;v.numberOfLines=0;v.textColor=color;
    v.font=[UIFont systemFontOfSize:size weight:weight];return v;
}
@interface Panel : UIView
@end
@implementation Panel
+ (Class)layerClass{return AVSampleBufferDisplayLayer.class;}
@end
@interface Home : UIViewController <AVPictureInPictureControllerDelegate,AVPictureInPictureSampleBufferPlaybackDelegate>
@end
@implementation Home {
    AVPictureInPictureController *pip;
    AVSampleBufferDisplayLayer *surface;
    UISegmentedControl *side;
    UISlider *level;
    UILabel *levelLabel;
    int elo;
    UISwitch *imperfect;
    uint32_t practiceSeed;
    UIButton *toggle;
    UILabel *notice;
    NSString *titleLine,*detail;
    NSTimer *tick;
    int channel;
    coach::Tracker tracker;
    coach::Cells candidate,last;
    double received,since;
    bool paused,valid,seen,locked;
    UIButton *pauseButton,*removeButton;
    UILabel *sessionNote;
    NSUInteger generation;
}
- (void)viewDidLoad{
    [super viewDidLoad];
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.backgroundColor=ink();
    UIScrollView *scroll=[UIScrollView new];scroll.translatesAutoresizingMaskIntoConstraints=NO;
    [self.view addSubview:scroll];
    UIStackView *stack=[UIStackView new];stack.axis=UILayoutConstraintAxisVertical;
    stack.spacing=15;stack.translatesAutoresizingMaskIntoConstraints=NO;
    [scroll addSubview:stack];
    UILayoutGuide *safe=self.view.safeAreaLayoutGuide,*content=scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leftAnchor constraintEqualToAnchor:safe.leftAnchor],[scroll.rightAnchor constraintEqualToAnchor:safe.rightAnchor],
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],[scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [stack.leftAnchor constraintEqualToAnchor:content.leftAnchor constant:22],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:22],
        [stack.rightAnchor constraintEqualToAnchor:content.rightAnchor constant:-22],
        [stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-24],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-44]
    ]];
    UILabel *brand=label(@"♞  Ход",34,UIFontWeightBold,UIColor.whiteColor);
    UILabel *badge=label(@"С БОТОМ",12,UIFontWeightBold,mint());
    badge.textAlignment=NSTextAlignmentRight;
    UIStackView *header=[[UIStackView alloc]initWithArrangedSubviews:@[brand,badge]];
    header.alignment=UIStackViewAlignmentCenter;
    [stack addArrangedSubview:header];
    Panel *preview=[Panel new];preview.clipsToBounds=YES;preview.layer.cornerRadius=19;
    [preview.heightAnchor constraintEqualToAnchor:preview.widthAnchor multiplier:0.42].active=YES;
    [stack addArrangedSubview:preview];
    surface=(AVSampleBufferDisplayLayer *)preview.layer;
    surface.videoGravity=AVLayerVideoGravityResizeAspect;
    UIStackView *settings=[UIStackView new];
    settings.axis=UILayoutConstraintAxisVertical;
    settings.spacing=14;
    settings.layoutMarginsRelativeArrangement=YES;
    settings.layoutMargins=UIEdgeInsetsMake(17,17,17,17);
    settings.backgroundColor=[UIColor colorWithRed:.10 green:.145 blue:.166 alpha:1];
    settings.layer.cornerRadius=21;
    settings.layer.cornerCurve=kCACornerCurveContinuous;
    [settings addArrangedSubview:label(@"Настройки партии",18,UIFontWeightBold,UIColor.whiteColor)];
    side=[[UISegmentedControl alloc]initWithItems:@[@"Играю белыми",@"Играю чёрными"]];
    side.selectedSegmentIndex=0;
    [side addTarget:self action:@selector(reset) forControlEvents:UIControlEventValueChanged];
    [settings addArrangedSubview:side];
    levelLabel=label(@"",16,UIFontWeightSemibold,mint());
    [settings addArrangedSubview:levelLabel];
    level=[UISlider new];level.minimumValue=100;level.maximumValue=1000;level.minimumTrackTintColor=mint();
    NSInteger saved=[NSUserDefaults.standardUserDefaults integerForKey:@"trainingLevel"];
    level.value=saved>=100&&saved<=1000?saved:700;
    [level addTarget:self action:@selector(changeLevel:) forControlEvents:UIControlEventValueChanged];
    [self changeLevel:level];
    [settings addArrangedSubview:level];
    [settings setCustomSpacing:3 afterView:levelLabel];
    practiceSeed=arc4random();
    imperfect=[UISwitch new];imperfect.onTintColor=[UIColor colorWithRed:.16 green:.61 blue:.36 alpha:1];
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"imperfectMoves":@YES}];
    imperfect.on=[NSUserDefaults.standardUserDefaults boolForKey:@"imperfectMoves"];
    [imperfect addTarget:self action:@selector(changeMode:) forControlEvents:UIControlEventValueChanged];
    UIStackView *mode=[[UIStackView alloc]initWithArrangedSubviews:@[label(@"Неидеальные ходы",16,UIFontWeightMedium,UIColor.whiteColor),imperfect]];
    mode.alignment=UIStackViewAlignmentCenter;mode.spacing=10;
    [settings addArrangedSubview:mode];
    [stack addArrangedSubview:settings];
    UIStackView *row=[UIStackView new];row.spacing=14;row.alignment=UIStackViewAlignmentCenter;
    RPSystemBroadcastPickerView *picker=[[RPSystemBroadcastPickerView alloc]initWithFrame:CGRectMake(0,0,50,50)];
    picker.backgroundColor=mint();picker.layer.cornerRadius=25;
    picker.overrideUserInterfaceStyle=UIUserInterfaceStyleLight;
    picker.showsMicrophoneButton=NO;
    NSURL *plugins=NSBundle.mainBundle.builtInPlugInsURL;
    if(plugins)for(NSURL *url in [NSFileManager.defaultManager contentsOfDirectoryAtURL:plugins includingPropertiesForKeys:nil options:0 error:nullptr]){
        if([url.pathExtension isEqualToString:@"appex"]){picker.preferredExtension=[NSBundle bundleWithURL:url].bundleIdentifier;break;}
    }
    [picker.widthAnchor constraintEqualToConstant:50].active=YES;
    [picker.heightAnchor constraintEqualToConstant:50].active=YES;
    [row addArrangedSubview:picker];[row addArrangedSubview:label(@"Запусти трансляцию «Ход»",16,UIFontWeightMedium,UIColor.whiteColor)];
    [stack addArrangedSubview:row];
    toggle=[UIButton buttonWithType:UIButtonTypeSystem];
    toggle.backgroundColor=mint();toggle.layer.cornerRadius=15;
    [toggle setTitleColor:ink() forState:UIControlStateNormal];toggle.titleLabel.font=[UIFont boldSystemFontOfSize:17];
    [toggle setTitle:@"Открыть поверх доски" forState:UIControlStateNormal];
    NSLayoutConstraint *height=[toggle.heightAnchor constraintEqualToConstant:52];height.priority=999;height.active=YES;
    [toggle addTarget:self action:@selector(show) forControlEvents:UIControlEventTouchUpInside];
    [toggle setImage:[UIImage systemImageNamed:@"pip.enter"] forState:UIControlStateNormal];
    toggle.tintColor=ink();
    toggle.titleEdgeInsets=UIEdgeInsetsMake(0,10,0,0);
    [stack addArrangedSubview:toggle];
    UIStackView *controls=[UIStackView new];controls.spacing=10;
    controls.distribution=UIStackViewDistributionFillEqually;
    pauseButton=[UIButton buttonWithType:UIButtonTypeSystem];
    removeButton=[UIButton buttonWithType:UIButtonTypeSystem];
    for(UIButton *button in @[pauseButton,removeButton]){
        button.backgroundColor=[UIColor colorWithWhite:1 alpha:.08];
        button.layer.cornerRadius=15;
        button.tintColor=UIColor.whiteColor;
        button.titleLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        [controls addArrangedSubview:button];
    }
    [controls.heightAnchor constraintEqualToConstant:48].active=YES;
    [pauseButton setTitle:@"  Пауза" forState:UIControlStateNormal];
    [pauseButton setImage:[UIImage systemImageNamed:@"pause.fill"] forState:UIControlStateNormal];
    [pauseButton addTarget:self action:@selector(pauseSession) forControlEvents:UIControlEventTouchUpInside];
    [removeButton setTitle:@"  Убрать" forState:UIControlStateNormal];
    [removeButton setImage:[UIImage systemImageNamed:@"xmark.circle"] forState:UIControlStateNormal];
    [removeButton addTarget:self action:@selector(removeSession) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:controls];
    sessionNote=label(@"",14,UIFontWeightMedium,mint());sessionNote.hidden=YES;
    [stack addArrangedSubview:sessionNote];
    [stack addArrangedSubview:label(@"Открой новую партию с ботом на Chess.com. Оставь доску целиком на экране, окно сдвинь за её границы.",16,UIFontWeightMedium,UIColor.whiteColor)];
    notice=label(@"",14,UIFontWeightMedium,mint());[stack addArrangedSubview:notice];
    [stack addArrangedSubview:label(@"Только для игры с ботом. В партии с человеком подсказки запрещены. Используй зелёную доску и фигуры Neo. Захват видит весь экран. Кадры обрабатываются на iPhone и не сохраняются. Останови трансляцию через красный индикатор iOS.",14,UIFontWeightRegular,UIColor.lightGrayColor)];
    UIButton *reset=[UIButton buttonWithType:UIButtonTypeSystem];
    [reset setTitle:@"Сбросить позицию" forState:UIControlStateNormal];reset.tintColor=mint();
    [reset addTarget:self action:@selector(reset) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:reset];
    channel=socket(AF_INET,SOCK_DGRAM,0);
    sockaddr_in a=localAddress();
    if(channel<0||bind(channel,(sockaddr*)&a,sizeof(a))<0){
        if(channel>=0){close(channel);}channel=-1;notice.text=@"Локальный канал занят. Перезапусти приложение.";
    }
    [self reset];
    AVAudioSession *audio=AVAudioSession.sharedInstance;
    NSError *error=nil;
    [audio setCategory:AVAudioSessionCategoryPlayback mode:AVAudioSessionModeMoviePlayback options:0 error:&error];
    [audio setActive:YES error:&error];if(error)notice.text=error.localizedDescription;
    if([AVPictureInPictureController isPictureInPictureSupported]){
        AVPictureInPictureControllerContentSource *source=[[AVPictureInPictureControllerContentSource alloc] initWithSampleBufferDisplayLayer:surface playbackDelegate:self];
        pip=[[AVPictureInPictureController alloc]initWithContentSource:source];pip.delegate=self;
        pip.requiresLinearPlayback=YES;
    }else notice.text=@"На этом устройстве режим «Картинка в картинке» недоступен.";
    tick=[NSTimer scheduledTimerWithTimeInterval:.12 target:self selector:@selector(update:) userInfo:nil repeats:YES];
}
- (void)pauseSession{
    if(locked)return;
    paused=!paused;generation++;valid=false;seen=false;
    [pauseButton setTitle:paused?@"  Продолжить":@"  Пауза" forState:UIControlStateNormal];
    [pauseButton setImage:[UIImage systemImageNamed:paused?@"play.fill":@"pause.fill"] forState:UIControlStateNormal];
    sessionNote.hidden=!paused;
    sessionNote.text=@"Подсказки на паузе. Трансляция экрана продолжается.";
    titleLine=paused?@"Пауза":@"Жду доску";detail=@"ТРЕНИРОВКА";
    [self draw];[pip invalidatePlaybackState];
}
- (void)removeSession{
    UIAlertController *sheet=[UIAlertController alertControllerWithTitle:@"Убрать до перезапуска?" message:@"Окно закроется, кнопка запуска исчезнет. Чтобы вернуть её, полностью закрой «Ход» и открой снова. Трансляцию останови отдельно через индикатор iOS." preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Убрать" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
        if(!self->paused)[self pauseSession];
        self->locked=true;
        [self->pip stopPictureInPicture];
        self->toggle.hidden=YES;self->pauseButton.enabled=NO;self->removeButton.enabled=NO;
        self->sessionNote.text=@"Подсказки выключены до перезапуска. Останови трансляцию через индикатор iOS.";
        self->titleLine=@"Выключено";[self draw];
    }]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)changeMode:(UISwitch *)sender{
    [NSUserDefaults.standardUserDefaults setBool:sender.on forKey:@"imperfectMoves"];
    valid=false;generation++;
}
- (void)changeLevel:(UISlider *)slider{
    int next=coach::Search::level((int)lroundf(slider.value/100.f)*100)*100;
    slider.value=next;
    if(next==elo)return;
    elo=next;
    [NSUserDefaults.standardUserDefaults setInteger:elo forKey:@"trainingLevel"];
    levelLabel.text=[NSString stringWithFormat:@"Сила подсказок    ≈ %d Эло",elo];
    valid=false;generation++;
}
- (void)reset{
    practiceSeed=arc4random();tracker=coach::Tracker{};valid=false;seen=false;received=0;generation++;
    if(!paused){titleLine=@"Жду доску";detail=@"НОВАЯ ПАРТИЯ";}
}
- (void)show{
    if(locked)return;
    if(pip.pictureInPictureActive){[pip stopPictureInPicture];return;}
    if(pip.pictureInPicturePossible){notice.text=@"";[pip startPictureInPicture];}
    else notice.text=@"Окно пока недоступно. Проверь настройки «Картинка в картинке» в iOS.";
}
- (void)update:(NSTimer *)timer{
    if(locked)return;
    Packet msg;bool got=false;
    for(int i=0;i<80&&channel>=0;i++){
        Packet next;
        if(recv(channel,&next,sizeof(next),MSG_DONTWAIT)!=sizeof(next))break;
        if(next.magic==0x424F5431){msg=next;got=true;}
    }
    if(paused)return;
    double now=NSProcessInfo.processInfo.systemUptime;
    if(got)received=now;
    if((got&&msg.state!=1)||(!got&&received&&now-received>1.8)){
        if(valid){valid=false;generation++;}
        seen=false;
        titleLine=got&&msg.state==0?@"Жду доску":@"Нет захвата";
        detail=got&&msg.state==0?@"ОТКРОЙ ИГРУ С БОТОМ":@"ЗАПУСТИ ТРАНСЛЯЦИЮ";
    }else if(got){
        coach::Cells c{};
        int us=side.selectedSegmentIndex? -1:1;
        for(int i=0;i<64;i++)c[us==1?(i^56):(i^7)]=msg.cells[i];
        if(!seen||c!=candidate){
            candidate=c;since=now;seen=true;valid=false;generation++;
            titleLine=@"Сверяю ход";detail=@"ДОСКА";
        }else if(now-since>.16&&(!valid||last!=c)){
            last=c;valid=true;
            if(!tracker.sync(c)){
                titleLine=@"Не вижу ход";detail=@"ПРОВЕРЬ ДОСКУ И ЦВЕТ";
            }else{
                auto board=tracker.board;
                if(board.moves().empty()){titleLine=board.check(board.us)?@"Мат":@"Пат";detail=@"ПАРТИЯ ЗАВЕРШЕНА";}
                else if(board.us!=us){titleLine=@"Ход бота";detail=@"ЖДУ ОТВЕТ";}
                else{
                    NSUInteger token=++generation;
                    int selectedLevel=elo;
                    bool usePractice=imperfect.on;
                    uint32_t seed=practiceSeed;
                    titleLine=@"Считаю…";detail=@"ТВОЙ ХОД";
                    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
                        auto m=coach::practice(board,selectedLevel,usePractice,seed);
                        auto u=m.text();
                        dispatch_async(dispatch_get_main_queue(),^{
                            if(token!=self->generation||u.size()<4)return;
                            self->titleLine=[NSString stringWithFormat:@"%c%c  →  %c%c%@",u[0],u[1],u[2],u[3],u.size()>4?(@[@"",@"",@" К",@" С",@" Л",@" Ф"])[m.p]:@""];
                            NSArray *names=@[@"",@"ПЕШКА",@"КОНЬ",@"СЛОН",@"ЛАДЬЯ",@"ФЕРЗЬ",@"КОРОЛЬ"];
                            self->detail=[NSString stringWithFormat:@"%@   ·   ≈ %d",names[std::abs(board.v[m.a])],selectedLevel];
                        });
                    });
                }
            }
        }
    }
    [self draw];
}
- (void)draw{
    if(surface.status==AVQueuedSampleBufferRenderingStatusFailed)[surface flush];
    if(!surface.readyForMoreMediaData)return;
    CVPixelBufferRef pb=nullptr;
    NSDictionary *attrs=@{(__bridge id)kCVPixelBufferIOSurfacePropertiesKey:@{}};
    if(CVPixelBufferCreate(NULL,800,336,kCVPixelFormatType_32BGRA,(__bridge CFDictionaryRef)attrs,&pb))return;
    if(CVPixelBufferLockBaseAddress(pb,0)!=kCVReturnSuccess){CVPixelBufferRelease(pb);return;}
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(CVPixelBufferGetBaseAddress(pb),800,336,8,CVPixelBufferGetBytesPerRow(pb),space,kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(space);
    if(ctx){
        CGContextTranslateCTM(ctx,0,336);CGContextScaleCTM(ctx,1,-1);UIGraphicsPushContext(ctx);
        [[UIColor colorWithRed:.115 green:.17 blue:.195 alpha:1] setFill];UIRectFill(CGRectMake(0,0,800,336));
        NSMutableParagraphStyle *style=[NSMutableParagraphStyle new];style.alignment=NSTextAlignmentCenter;
        [detail drawInRect:CGRectMake(0,57,800,65) withAttributes:@{NSFontAttributeName:[UIFont boldSystemFontOfSize:35],NSForegroundColorAttributeName:mint(),NSParagraphStyleAttributeName:style}];
        [titleLine drawInRect:CGRectMake(0,120,800,180) withAttributes:@{NSFontAttributeName:[UIFont systemFontOfSize:titleLine.length>10?81:105 weight:UIFontWeightBold],NSForegroundColorAttributeName:UIColor.whiteColor,NSParagraphStyleAttributeName:style}];
        UIGraphicsPopContext();CGContextRelease(ctx);
    }
    CVPixelBufferUnlockBaseAddress(pb,0);
    CMVideoFormatDescriptionRef fmt=nullptr;
    if(!CMVideoFormatDescriptionCreateForImageBuffer(NULL,pb,&fmt)){
        CMSampleTimingInfo timing={CMTimeMake(1,8),CMClockGetTime(CMClockGetHostTimeClock()),kCMTimeInvalid};
        CMSampleBufferRef sample=nullptr;
        if(!CMSampleBufferCreateReadyWithImageBuffer(NULL,pb,fmt,&timing,&sample)){
            CFArrayRef a=CMSampleBufferGetSampleAttachmentsArray(sample,true);
            if(a)CFDictionarySetValue((CFMutableDictionaryRef)CFArrayGetValueAtIndex(a,0),kCMSampleAttachmentKey_DisplayImmediately,kCFBooleanTrue);
            [surface enqueueSampleBuffer:sample];CFRelease(sample);
        }
        CFRelease(fmt);
    }
    CVPixelBufferRelease(pb);
}
- (void)pictureInPictureController:(AVPictureInPictureController *)p failedToStartPictureInPictureWithError:(NSError *)err{notice.text=err.localizedDescription;}
- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)p{[toggle setTitle:@"Закрыть окно" forState:UIControlStateNormal];}
- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)p{[toggle setTitle:@"Открыть поверх доски" forState:UIControlStateNormal];}
- (void)pictureInPictureController:(AVPictureInPictureController *)p setPlaying:(BOOL)playing{if(!locked&&paused==bool(playing))[self pauseSession];}
- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)p{return paused;}
- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)p{return CMTimeRangeMake(kCMTimeZero,kCMTimePositiveInfinity);}
- (void)pictureInPictureController:(AVPictureInPictureController *)p didTransitionToRenderSize:(CMVideoDimensions)size{}
- (void)pictureInPictureController:(AVPictureInPictureController *)p skipByInterval:(CMTime)t completionHandler:(void (^)(void))done{done();}
@end
@interface Delegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation Delegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)opts{
    self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController=[Home new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(Delegate.class));}}
