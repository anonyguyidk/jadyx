// Force-define _M_X64 so winnt.h doesn't raise C1189 "No Target Architecture"
// during MSVC x64 UWP/WindowsStore compilation. This header is force-included
// via /FI compile option for the common library target.
#ifndef _M_X64
#define _M_X64
#endif
