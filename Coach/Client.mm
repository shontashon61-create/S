#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#include "Chess.hpp"
using namespace coach;
@interface Client : UIViewController<WKScriptMessageHandler,WKNavigationDelegate>
@end
@implementation Client {
    WKWebView *web;
    UIView *bar;
    UIStackView *landing,*actions;
    UILabel *brand;
    UIButton *back,*menu,*resume;
    BOOL inGame;
    Tracker tracker;
    uint32_t seed;
    BOOL hiddenForSession;
    dispatch_queue_t queue;
}
- (void)viewDidLoad{
    [super viewDidLoad];
    self.view.backgroundColor=[UIColor colorWithWhite:.13 alpha:1];
    seed=arc4random();queue=dispatch_queue_create("hod.engine",DISPATCH_QUEUE_SERIAL);
    WKWebViewConfiguration *config=[WKWebViewConfiguration new];
    [config.userContentController addScriptMessageHandler:self name:@"hod"];
    NSString *script=[NSString stringWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"panel" ofType:@"js"] encoding:NSUTF8StringEncoding error:nullptr];
    if([script containsString:@"function arrange(board)"]){
        NSString *bridge=@"let lastUI='';window.hodControl=i=>{if(i<0)leave();else $('south').querySelectorAll('button')[i]?.click()};"
        @"$('north').querySelector('nav').style.visibility='hidden';$('south').querySelector('footer').style.visibility='hidden';"
        @"function syncUI(){let state=scene.hidden?'site':shade.hidden?'game':'sheet';if(lastUI!==state){lastUI=state;send({op:'layout',state})}}"
        @"new MutationObserver(syncUI).observe(scene,{attributes:true,attributeFilter:['hidden']});new MutationObserver(syncUI).observe(shade,{attributes:true,attributeFilter:['hidden']});function arrange(board){";
        script=[script stringByReplacingOccurrencesOfString:@"function arrange(board){" withString:bridge];
    }
    [config.userContentController addUserScript:[[WKUserScript alloc]initWithSource:script injectionTime:WKUserScriptInjectionTimeAtDocumentEnd forMainFrameOnly:YES]];
    web=[[WKWebView alloc]initWithFrame:CGRectZero configuration:config];
    web.navigationDelegate=self;web.allowsBackForwardNavigationGestures=YES;
    web.scrollView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:web];[self setupUI];
}
- (UIStatusBarStyle)preferredStatusBarStyle{return UIStatusBarStyleLightContent;}
- (UIButton *)button:(NSString *)title icon:(NSString *)symbol tag:(NSInteger)t{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    UIButtonConfiguration *c=[UIButtonConfiguration plainButtonConfiguration];
    c.title=title;c.image=[UIImage systemImageNamed:symbol];c.imagePadding=7;
    c.baseForegroundColor=[UIColor colorWithRed:.81 green:.88 blue:.83 alpha:1];
    if(t>=10){c.imagePlacement=NSDirectionalRectEdgeTop;c.contentInsets=NSDirectionalEdgeInsetsMake(2,0,2,0);
        c.attributedTitle=[[NSAttributedString alloc]initWithString:title attributes:@{NSFontAttributeName:[UIFont systemFontOfSize:12 weight:UIFontWeightMedium]}];}
    b.configuration=c;b.tag=t;
    [b addTarget:self action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside];return b;
}
- (void)setupUI{
    self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    self.view.backgroundColor=[UIColor colorWithRed:.075 green:.16 blue:.13 alpha:1];
    web.hidden=YES;
    bar=[UIView new];[self.view addSubview:bar];
    back=[self button:@"" icon:@"chevron.left" tag:4];back.accessibilityLabel=@"Назад";[bar addSubview:back];
    brand=[UILabel new];brand.text=@"♟  Hod";brand.font=[UIFont boldSystemFontOfSize:21];brand.textAlignment=NSTextAlignmentCenter;[bar addSubview:brand];
    menu=[self button:@"" icon:@"house" tag:5];menu.accessibilityLabel=@"Главная";[bar addSubview:menu];
    actions=[UIStackView new];actions.distribution=UIStackViewDistributionFillEqually;
    NSArray *names=@[@"Настройки",@"Сдаться",@"Подсказка",@"Отменить"];
    NSArray *icons=@[@"slider.horizontal.3",@"flag.fill",@"lightbulb.fill",@"arrow.uturn.backward"];
    for(int i=0;i<4;i++)[actions addArrangedSubview:[self button:names[i] icon:icons[i] tag:i+10]];
    [self.view addSubview:actions];
    landing=[UIStackView new];landing.axis=UILayoutConstraintAxisVertical;landing.spacing=14;
    UILabel *title=[UILabel new];title.text=@"♞  Hod";title.font=[UIFont boldSystemFontOfSize:42];title.textAlignment=NSTextAlignmentCenter;
    [landing addArrangedSubview:title];[landing setCustomSpacing:36 afterView:title];
    NSArray *items=@[@"Продолжить",@"Играть онлайн",@"Играть с ботами",@"Задачи"];
    NSArray *marks=@[@"play.fill",@"person.2.fill",@"cpu",@"puzzlepiece.fill"];
    for(int i=0;i<4;i++){
        UIButton *b=[self button:items[i] icon:marks[i] tag:i];
        b.backgroundColor=i==1?[UIColor colorWithRed:.31 green:.52 blue:.17 alpha:1]:[UIColor colorWithWhite:1 alpha:.09];
        b.layer.cornerRadius=17;b.layer.cornerCurve=kCACornerCurveContinuous;
        [b.heightAnchor constraintEqualToConstant:62].active=YES;[landing addArrangedSubview:b];
        if(!i){resume=b;b.hidden=YES;}
    }
    [self.view addSubview:landing];bar.hidden=actions.hidden=YES;
}
- (void)tapped:(UIButton *)b{
    [[[UISelectionFeedbackGenerator alloc]init] selectionChanged];
    NSInteger t=b.tag;
    if(t==5||(t==4&&!inGame&&!web.canGoBack)){
        resume.hidden=NO;landing.hidden=NO;web.hidden=bar.hidden=actions.hidden=YES;
    }else if(t==4){
        if(inGame)[web evaluateJavaScript:@"window.hodControl?.(-1)" completionHandler:nil];
        else [web goBack];
    }else if(t>=10){
        [web evaluateJavaScript:[NSString stringWithFormat:@"window.hodControl?.(%ld)",(long)t-10] completionHandler:nil];
    }else{
        landing.hidden=YES;bar.hidden=web.hidden=NO;
        if(t){inGame=NO;NSString *url=@[@"",@"https://www.chess.com/play/online",@"https://www.chess.com/play/computer",@"https://www.chess.com/puzzles"][t];
            [web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:url]]];}
        actions.hidden=!inGame;
    }
    [self.view setNeedsLayout];
}
- (void)home{[web reload];}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];
    CGRect f=self.view.safeAreaLayoutGuide.layoutFrame;
    CGFloat x=f.origin.x,y=f.origin.y,w=f.size.width,h=f.size.height;
    CGFloat mw=MIN(420,w-40);
    CGSize fit=[landing systemLayoutSizeFittingSize:UILayoutFittingCompressedSize];
    landing.frame=CGRectMake(x+(w-mw)/2,y+(h-fit.height)/2,mw,fit.height);
    bar.frame=CGRectMake(x,y,w,48);back.frame=CGRectMake(4,0,48,48);menu.frame=CGRectMake(w-52,0,48,48);
    brand.frame=CGRectMake(54,0,w-108,48);
    web.frame=inGame?f:CGRectMake(x,y+48,w,h-48);
    actions.frame=CGRectMake(x,y+h-68,w,64);
}
- (void)webView:(WKWebView *)v didStartProvisionalNavigation:(WKNavigation *)nav{
    inGame=NO;bar.hidden=web.hidden;actions.hidden=YES;[self.view setNeedsLayout];
}
- (void)webView:(WKWebView *)v didFailProvisionalNavigation:(WKNavigation *)n withError:(NSError *)e{
    if(e.code==NSURLErrorCancelled)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Не удалось открыть Chess.com" message:e.localizedDescription preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Повторить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){[self home];}]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)v{[v reload];}
- (void)userContentController:(WKUserContentController *)c didReceiveScriptMessage:(WKScriptMessage *)m{
    if(!m.frameInfo.isMainFrame||![web.URL.host isEqualToString:@"www.chess.com"]||![m.body isKindOfClass:NSDictionary.class])return;
    NSDictionary *d=m.body;
    if([@"hide" isEqual:d[@"op"]]){hiddenForSession=YES;inGame=NO;actions.hidden=YES;bar.hidden=web.hidden;[self.view setNeedsLayout];}
    if(!hiddenForSession&&[@"layout" isEqual:d[@"op"]]){
        inGame=[@"game" isEqual:d[@"state"]]||[@"sheet" isEqual:d[@"state"]];
        actions.hidden=web.hidden||![@"game" isEqual:d[@"state"]];
        bar.hidden=web.hidden||[@"sheet" isEqual:d[@"state"]];
        [self.view setNeedsLayout];return;
    }
    if(hiddenForSession){[web evaluateJavaScript:@"window.hodHide?.()" completionHandler:nil];return;}
    if([@"home" isEqual:d[@"op"]]){[web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://www.chess.com/play/computer"]]];return;}
    if(![web.URL.path hasPrefix:@"/play/computer"]&&![web.URL.path hasPrefix:@"/play/bots"]&&![web.URL.path hasPrefix:@"/game/live"]&&![web.URL.path hasPrefix:@"/play/online"]&&![web.URL.path hasPrefix:@"/live"])return;
    NSString *s=d[@"board"];
    if(![s isKindOfClass:NSString.class]||s.length!=64)return;
    for(NSString *k in @[@"elo",@"turn",@"id",@"soft"])if(![d[k] isKindOfClass:NSNumber.class])return;
    Cells colors{};
    for(int i=0;i<64;i++){int x=[s characterAtIndex:i]-'1';if(x< -1||x>1)return;colors[i]=x;}
    int elo=std::clamp([d[@"elo"] intValue],100,1000),side=[d[@"turn"] intValue],token=[d[@"id"] intValue];
    bool soft=[d[@"soft"] boolValue];
    dispatch_async(queue,^{
        NSMutableArray *out=[NSMutableArray array];
        NSString *status=@"Начни новую партию";
        if(self->tracker.sync(colors)){
            Board b=self->tracker.board;
            status=@"Ход соперника";
            if(b.us==side){
                Move best=practice(b,elo,soft,self->seed);
                status=best.a<0?@"Партия завершена":@"Твой ход";
                std::vector<std::pair<int,Move>> scores;
                for(auto move:b.moves()){
                    Board q=b.play(move);
                    int score=32000;
                    auto replies=q.moves();
                    if(replies.empty())score=q.check(q.us)?30000:0;
                    for(auto reply:replies){
                        Board next=q.play(reply);
                        int value=evaluate(next);
                        if(next.check(next.us)&&next.moves().empty())value=-30000;
                        score=std::min(score,value);
                    }
                    scores.emplace_back(score,move);
                }
                std::stable_sort(scores.begin(),scores.end(),[&](auto a,auto z){
                    auto rank=[&](auto p){return p.first==-30000?-30000:(p.second.text()==best.text()?100000:p.first);};
                    return rank(a)>rank(z);
                });
                for(auto p:scores){
                    Move mv=p.second;
                    Board after=b.play(mv);
                    NSString *hint=@"Ход";
                    if(mv.p)hint=@"Превращение";
                    else if(std::abs(b.v[mv.a])==King&&std::abs(mv.a-mv.b)==2)hint=@"Рокировка";
                    else if(b.v[mv.b]||(std::abs(b.v[mv.a])==Pawn&&mv.b==b.ep))hint=@"Взятие";
                    if(after.check(after.us))hint=@"Шах";
                    if(p.first==30000)hint=@"Мат";
                    if(p.first==-30000)hint=@"Опасность мата";
                    [out addObject:@[@(mv.a),@(mv.b),@(p.first),hint]];
                    if(out.count==3)break;
                }
            }
        }
        NSData *data=[NSJSONSerialization dataWithJSONObject:@[@(token),status,out] options:0 error:nullptr];
        NSString *js=[NSString stringWithFormat:@"window.hodResult?.(%@)",[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding]];
        dispatch_async(dispatch_get_main_queue(),^{[self->web evaluateJavaScript:js completionHandler:nil];});
    });
}
@end
@interface Delegate:UIResponder<UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation Delegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)opts{
 self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
 self.window.rootViewController=[Client new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(Delegate.class));}}
