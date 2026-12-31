#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#include "Chess.hpp"
using namespace coach;
@interface Client : UIViewController<WKScriptMessageHandler,WKNavigationDelegate>
@end
@implementation Client {
    WKWebView *web;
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
    [config.userContentController addUserScript:[[WKUserScript alloc]initWithSource:script injectionTime:WKUserScriptInjectionTimeAtDocumentEnd forMainFrameOnly:YES]];
    web=[[WKWebView alloc]initWithFrame:CGRectZero configuration:config];
    web.navigationDelegate=self;web.allowsBackForwardNavigationGestures=YES;
    web.scrollView.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:web];[self home];
}
- (void)home{
    [web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://www.chess.com/play/online"]]];
}
- (void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];web.frame=self.view.safeAreaLayoutGuide.layoutFrame;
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
    if([@"hide" isEqual:d[@"op"]])hiddenForSession=YES;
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
                    scores.emplace_back(-evaluate(q),move);
                }
                std::stable_sort(scores.begin(),scores.end(),[&](auto a,auto z){
                    auto rank=[&](auto p){return p.second.text()==best.text()?100000:p.first;};
                    return rank(a)>rank(z);
                });
                for(auto p:scores){
                    [out addObject:@[@(p.second.a),@(p.second.b),@(p.first)]];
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
