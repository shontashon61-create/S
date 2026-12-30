#pragma once
#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>
#include <array>
#include <cstdint>
struct Packet {
    uint32_t magic=0x424F5431;
    int32_t state=0; // 0 searching, 1 board, 2 ended
    std::array<int8_t,64> cells{};
};
inline sockaddr_in localAddress(){
    sockaddr_in a{};
    a.sin_len=sizeof(a);a.sin_family=AF_INET;
    a.sin_addr.s_addr=htonl(INADDR_LOOPBACK);a.sin_port=htons(48726);
    return a;
}
