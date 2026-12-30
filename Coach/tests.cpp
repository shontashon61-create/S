#include "Chess.hpp"
#include <cassert>
#include <iostream>
using namespace coach;
int perft(const Board& b,int depth){
    if(!depth)return 1;
    int n=0;for(auto m:b.moves())n+=perft(b.play(m),depth-1);return n;
}
Board make(Board b,std::string uci){
    for(auto m:b.moves())if(m.text()==uci)return b.play(m);
    std::cerr<<uci<<" invalid\n";std::abort();
}
int main(){
    Board b;Tracker t;
    assert(perft(b,4)==197281);
    for(auto s:{"e2e4","c7c5","g1f3","d7d6","f1b5","b8c6","e1g1"}){
        b=make(b,s);assert(t.sync(b.colors())&&t.board.v==b.v);
    }
    assert(t.sync(Board().colors()));
    assert(t.sync(make(make(Board(),"d2d4"),"g8f6").colors()));
    assert(!t.sync(Cells{}));
    b=Board();
    for(auto s:{"e2e4","a7a5","e4e5","d7d5","e5d6"})b=make(b,s);
    assert(!b.v[35]&&b.v[43]==Pawn);
    b=Board();
    for(auto s:{"f2f3","e7e5","g2g4"})b=make(b,s);
    assert(Search().best(b).text()=="d8h4");
    assert(Search::level(-100)==1 && Search::level(1400)==10);
    int lastBudget=0;
    for(int elo=100;elo<=1000;elo+=100){
        Search search;
        Move result=search.best(Board(),elo);
        assert(search.nodes<=search.limit&&search.limit>lastBudget);
        lastBudget=search.limit;
        make(Board(),result.text());
        assert(search.best(b,elo).text()=="d8h4");
        assert(search.best(make(b,"d8h4"),elo).a==-1);
    }
    int alternatives=0;
    for(int i=1;i<=30;i++){
        auto a=practice(Board(),100,true,i);
        assert(a.text()==practice(Board(),100,true,i).text());
        make(Board(),a.text());
        alternatives+=a.text()!=practice(Board(),100,false,i).text();
        assert(practice(b,700,true,i).text()=="d8h4");
    }
    assert(alternatives>0);
    std::cout<<"Chess tests OK. Opening: "<<Search().best(Board()).text()<<"\n";
}
