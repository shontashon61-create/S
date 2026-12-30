#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
namespace coach {
// Input is the Y plane or a packed BGRA buffer. No frames are retained.
struct Image {
    const uint8_t* bytes;
    int width,height,stride,step;
    int at(int x,int y)const{
        auto p=bytes+y*stride+x*step;
        return step==1?p[0]:(p[0]*29+p[1]*150+p[2]*77)>>8;
    }
};
struct Grid {
    int left=0,top=0,size=0;
    int score(const Image& im,int tolerance)const{
        // Alternate signs reject text baselines, toolbars and solid rectangles.
        int quality=0;
        for(int i=1;i<=7;i++){
            int y=top+size*i/8;
            for(int j=0;j<8;j++){
                int x=left+size*(2*j+1)/16;
                int diff=(im.at(x,y-tolerance)-im.at(x,y+tolerance))*((i+j)%2?1:-1);
                quality+=std::clamp(diff,-50,50);
                int xx=left+size*i/8,yy=top+size*(2*j+1)/16;
                diff=(im.at(xx-tolerance,yy)-im.at(xx+tolerance,yy))*((i+j)%2?1:-1);
                quality+=std::clamp(diff,-50,50);
            }
        }
        return quality;
    }
    bool find(const Image& im){
        if(!im.bytes||im.width<240||im.height<im.width)return false;
        int w=im.width,h=im.height;
        if(size&&size<=w&&top+size<=h&&left+size<=w&&score(im,std::max(2,w/190))>3150)return true;
        int high=0;Grid best;
        int dy=std::max(2,w/190),dx=std::max(1,w/300);
        for(int l=0;l<=w/10;l+=dx){
            int s=w-2*l;
            for(int y=0;y+s<=h;y+=dy){
                Grid g{l,y,s};
                int q=g.score(im,dy+1);
                if(q>high){high=q;best=g;}
            }
        }
        if(high<2700){size=0;return false;}
        Grid rough=best;high=0;
        for(int l=std::max(0,rough.left-2*dx);l<=rough.left+2*dx;l++){
            int s=w-2*l;
            for(int y=std::max(0,rough.top-3*dy);y<=rough.top+3*dy&&y+s<=h;y++){
                Grid g{l,y,s};int q=g.score(im,1);
                if(q>high){high=q;best=g;}
            }
        }
        *this=best;
        return high>=2100;
    }
    int classify(const Image& im,int col,int row) const {
        auto get=[&](int i,int j){
            return im.at(left+(col*40+i)*size/320,top+(row*40+j)*size/320);
        };
        // Use the narrow central band for fill colour and a wider area for outline.
        int dark=0,bright=0,ink=0,peak=0;
        for(int j=7;j<=34;j++)for(int i=5;i<=35;i++){
            int y=get(i,j);
            ink+=y<99;
            if(i>=16&&i<=24&&j>=13&&j<=30){
                bright+=y>=197;dark+=y<112;
            }
            if(i>9&&i<31&&j>=11&&j<=29)peak+=y>=222;
        }
        if(ink<23)return 0;
        if(bright>=56&&(bright>dark||(dark<100&&peak>100)))return 1;
        if(dark>=45)return -1;
        return peak>=105?1:0;
    }
    std::array<int8_t,64> read(const Image& im)const{
        std::array<int8_t,64> out{};
        for(int y=0;y<8;y++)for(int x=0;x<8;x++)out[y*8+x]=classify(im,x,y);
        return out;
    }
};
}
