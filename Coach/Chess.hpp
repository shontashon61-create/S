#pragma once
#include <algorithm>
#include <array>
#include <vector>
#include <cstdint>
#include <string>
#include <cmath>
#include <chrono>
#include "Weights.hpp"

namespace coach {
enum { Pawn=1,Knight,Bishop,Rook,Queen,King };
struct Move {
    int a=-1,b=-1,p=0;
    std::string text() const {
        if(a<0)return "";
        std::string s="a1a1";
        s[0]+=a%8;s[1]+=a/8;s[2]+=b%8;s[3]+=b/8;
        if(p)s+="  nbrq"[p];
        return s;
    }
};
using Cells=std::array<int8_t,64>;
inline int sq(int x,int y){return x<0||x>7||y<0||y>7?-1:8*y+x;}
inline constexpr int directions[][2]={{0,1},{0,-1},{1,0},{-1,0},{1,1},{-1,1},{1,-1},{-1,-1},
{1,2},{2,1},{-1,2},{-2,1},{1,-2},{2,-1},{-1,-2},{-2,-1}};
struct Board {
    Cells v{};
    int us=1,rights=15,ep=-1;
    Board(){
        for(int i=0;i<8;i++){
            int t="42356324"[i]-'0';
            v[i]=t;v[8+i]=1;v[48+i]=-1;v[56+i]=-t;
        }
    }
    bool attacked(int s,int by)const{
        for(int d=0;d<16;d++){
            int x=s%8,y=s/8;
            for(int j=1;;j++){
                x+=directions[d][0];y+=directions[d][1];
                int f=sq(x,y); if(f<0)break;
                int t=by*v[f];
                if(d>=8){if(t==Knight)return true; break;}
                if(!t)continue;
                if(t==Queen||t==(d<4?Rook:Bishop))return true;
                if(j==1&&(t==King||(d>=4&&t==Pawn&&y+by==s/8)))return true;
                break;
            }
        }
        return false;
    }
    bool check(int who)const{
        auto i=std::find(v.begin(),v.end(),who*King);
        return i==v.end()||attacked(int(i-v.begin()),-who);
    }
    Board play(Move m)const{
        Board n=*this;
        int a=m.a,b=m.b,t=us*v[a];
        n.ep=-1;
        if(t==Pawn){
            if(b==ep)n.v[b-8*us]=0;
            if(std::abs(b-a)==16)n.ep=(a+b)/2;
        }
        if(t==King){
            n.rights&=us==1?12:3;
            if(std::abs(b-a)==2){
                int r=b>a?a+3:a-4;
                n.v[(a+b)/2]=n.v[r]; n.v[r]=0;
            }
        }
        for(int x:{a,b}){
            if(x==7)n.rights&=~1;
            if(x==0)n.rights&=~2;
            if(x==63)n.rights&=~4;
            if(x==56)n.rights&=~8;
        }
        n.v[b]=m.p?us*m.p:v[a];n.v[a]=0;n.us=-us;
        return n;
    }
    std::vector<Move> moves()const{
        std::vector<Move> out;out.reserve(48);
        for(int a=0;a<64;a++){
            int t=us*v[a],x=a%8,y=a/8;
            if(t<=0)continue;
            auto add=[&](int b){
                if(b<0||us*v[b]>0||us*v[b]==-King)return;
                Move m{a,b};
                if(play(m).check(us))return;
                if(t==Pawn&&(b<8||b>=56)){
                    for(int p:{Queen,Rook,Bishop,Knight})out.push_back({a,b,p});
                }else out.push_back(m);
            };
            if(t==Pawn){
                int b=sq(x,y+us);
                if(b>=0&&!v[b]){
                    add(b);
                    if(y==(us==1?1:6)&&!v[a+16*us])add(a+16*us);
                }
                for(int i:{-1,1}){
                    b=sq(x+i,y+us);
                    if(b>=0&&(us*v[b]<0||b==ep))add(b);
                }
                continue;
            }
            if(t==King&&a==(us==1?4:60)&&!check(us)){
                for(int i:{1,-1}){
                    int bit=(us==1?1:4)*(i==1?1:2);
                    if((rights&bit)&&v[a+(i==1?3:-4)]==us*Rook&&!v[a+i]&&!v[a+2*i]
                       &&(i==1||!v[a-3])&&!play({a,a+i}).check(us))add(a+2*i);
                }
            }
            for(int d=t==Knight?8:t==Bishop?4:0;d<(t==Knight?16:t==Rook?4:8);d++){
                int xx=x,yy=y;
                for(;;){
                    xx+=directions[d][0];yy+=directions[d][1];
                    int b=sq(xx,yy); if(b<0)break;
                    add(b);
                    if(v[b]||t==King||t==Knight)break;
                }
            }
        }
        return out;
    }
    Cells colors()const{
        Cells c{};
        for(int i=0;i<64;i++)c[i]=(v[i]>0)-(v[i]<0);
        return c;
    }
};
struct Tracker {
    Board board;
    bool sync(const Cells& frame){
        if(board.colors()==frame)return true;
        if(Board().colors()==frame){board=Board();return true;}
        // Match only unique legal continuations. The supported promotion is queen.
        auto first=board.moves();
        int hits=0;Board result;
        for(auto m:first){
            if(m.p&&m.p!=Queen)continue;
            Board n=board.play(m);
            if(n.colors()==frame){result=n;hits++;}
        }
        if(!hits)for(auto m:first){
            if(m.p&&m.p!=Queen)continue;
            Board n=board.play(m);
            auto colors=n.colors();
            int different=0;
            for(int i=0;i<64;i++)different+=colors[i]!=frame[i];
            if(different>4)continue;
            for(auto r:n.moves()){
                if(r.p&&r.p!=Queen)continue;
                Board q=n.play(r);
                if(q.colors()==frame){result=q;hits++;}
            }
        }
        if(hits==1)board=result;
        return hits==1;
    }
};
constexpr int value[]={0,100,320,334,500,915,20000};
// Residual network, 768 one-hot inputs oriented to the side to move.
// Parameters use Q12. Accumulate only occupied squares.
inline int neural(const Board& b){
    int h[16];
    for(int j=0;j<16;j++)h[j]=hodnet::bias[j];
    for(int i=0;i<64;i++){
        int p=b.v[i]*b.us;
        if(!p)continue;
        int idx=(p>0?p-1:5-p)*64+(b.us>0?i:(i^56));
        for(int j=0;j<16;j++)h[j]+=hodnet::input[idx][j];
    }
    int64_t z=int64_t(hodnet::offset[0])*4096;
    for(int j=0;j<16;j++)z+=int64_t(std::max(0,h[j]))*hodnet::output[j];
    return std::clamp(int(100*z/(4096*4096)),-180,180);
}
inline int classical(const Board& b){
    int score=0,phase=0;
    for(int p:b.v)if(std::abs(p)>1&&std::abs(p)<King)phase+=value[std::abs(p)];
    for(int i=0;i<64;i++)if(int f=b.v[i]){
        int p=std::abs(f),side=f>0?1:-1,x=i%8,y=side==1?i/8:7-i/8;
        int center=14-std::abs(2*x-7)-std::abs(2*y-7);
        int s=value[p];
        switch(p){
            case Pawn:s+=y*7+center*2+(y>=3&&(x==3||x==4)?15:0)+(y==6?60:0);break;
            case Knight:s+=center*5-(y==0?16:0);break;
            case Bishop:s+=center*3-(y==0?12:0);break;
            case Rook:s+=y==6?18:0;break;
            case Queen:s+=phase>6000?-y*4:center;break;
            case King:s+=phase<2200?center*5:(y==0&&(x==6||x==2)?42:0)-center*4;break;
        }
        score+=side*s;
    }
    return b.us*score;
}
inline int evaluate(const Board& b){return classical(b)+neural(b);}
struct Search {
    using Clock=std::chrono::steady_clock;
    Clock::time_point deadline;
    int nodes=0,limit=0,extra=0;bool stop=false;
    static int level(int elo){return std::clamp(elo,100,1000)/100;}
    static int budget(int elo){
        constexpr int limits[]={64,120,220,380,650,1100,1900,3300,5700,10000};
        return limits[level(elo)-1];
    }
    Move root;
    int run(const Board& b,int depth,int alpha,int beta,int ply){
        if(nodes>=limit||((nodes&255)==0&&Clock::now()>=deadline)){stop=true;return 0;}
        ++nodes;
        auto list=b.moves();
        bool check=b.check(b.us);
        if(list.empty())return check?-30000+ply:0;
        if(depth<=-extra)return evaluate(b);
        if(depth<=0&&!check){
            alpha=std::max(alpha,evaluate(b));
            if(alpha>=beta)return alpha;
        }
        auto order=[&](Move m){
            return value[m.p]+10*value[std::abs(b.v[m.b])]-value[std::abs(b.v[m.a])]/10;
        };
        std::sort(list.begin(),list.end(),[&](Move a,Move z){return order(a)>order(z);});
        for(auto m:list){
            if(depth<=0&&!check&&!b.v[m.b]&&!m.p&&!(std::abs(b.v[m.a])==Pawn&&m.b==b.ep))continue;
            int s=-run(b.play(m),depth-1,-beta,-alpha,ply+1);
            if(stop)return 0;
            if(s>alpha){alpha=s;if(!ply)root=m;}
            if(alpha>=beta)break;
        }
        return alpha;
    }
    Move best(const Board& b,int elo=1000,int ms=370){
        limit=budget(elo);extra=level(elo)/3;
        deadline=Clock::now()+std::chrono::milliseconds(ms);nodes=0;stop=false;
        Move answer;root={};
        // Guarantee a legal fallback even when the first iteration exceeds the budget.
        int maxStatic=-32001;
        for(auto m:b.moves()){
            Board q=b.play(m);
            if(q.check(q.us)&&q.moves().empty())return m;
            int score=-evaluate(q);
            if(score>maxStatic){maxStatic=score;answer=m;}
        }
        for(int d=1;d<=6;d++){
            int s=run(b,d,-32000,32000,0);
            if(stop)break;
            answer=root;
            if(std::abs(s)>29000||answer.a<0)break;
        }
        return answer;
    }
};
// A training option: sometimes choose by immediate gains and development
// without checking the reply. A session seed keeps the same board stable.
inline Move practice(const Board& b,int elo,bool imperfect,uint32_t seed){
    int level=Search::level(elo);
    auto hash=[&](uint32_t x){seed=(seed^x)*16777619u;};
    for(auto p:b.v)hash(uint32_t(p+6));
    hash(b.us+1);hash(b.ep+1);hash(b.rights);hash(level);
    auto next=[&](){
        seed^=seed<<13;seed^=seed>>17;seed^=seed<<5;
        return seed;
    };
    if(!imperfect||int(next()%100)>=64-5*level)return Search().best(b,elo);
    auto options=b.moves();
    Move pick;
    int high=-32001;
    for(auto m:options){
        Board q=b.play(m);
        if(q.check(q.us)&&q.moves().empty())return m;
        // A shallow learner can miss a recapture or overlook a threat.
        int score=-evaluate(q);
        int uncertainty=210-15*level;
        score+=int(next()%uint32_t(2*uncertainty+1))-uncertainty;
        if(score>high){pick=m;high=score;}
    }
    return pick;
}

}
