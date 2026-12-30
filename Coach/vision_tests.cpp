#include "Vision.hpp"
#include <vector>
#include <cassert>
#include <iostream>
using namespace coach;
int main(){
    for(int w:{390,720,1125})for(int margin:{0,9,24}){
        int h=w*2,top=w/3+35,s=w-2*margin;
        std::vector<uint8_t> v(w*h,33);
        Image frame{v.data(),w,h,w,1};
        Grid g;
        assert(!g.find(frame));
        for(int y=0;y<s;y++)for(int x=0;x<s;x++){
            int r=y*8/s,c=x*8/s;
            double a=double(x)*8/s-c-.5,b=double(y)*8/s-r-.5;
            double d=a*a+b*b;
            int color=(r+c)%2?144:233;
            if((r<2||r>=6)&&d<.085)color=r<2||d>.06?44:248;
            v[(y+top)*w+x+margin]=color;
        }
        assert(g.find(frame));
        auto cells=g.read(frame);
        for(int p=0;p<64;p++)assert(cells[p]==(p<16?-1:p>=48?1:0));
        assert(g.find(frame));
    }
    std::cout<<"Grid tests OK\n";
}
