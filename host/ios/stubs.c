int JNI_OnLoad_jaas(void *vm, void *reserved) {
    return 0x00010008;
}

void Java_com_sun_security_auth_module_UnixSystem_getUnixInfo(void *env, void *self) {
}

#include <TargetConditionals.h>
#if !TARGET_OS_SIMULATOR
#include <libkern/OSCacheControl.h>

void __clear_cache(void *start, void *end) {
    sys_icache_invalidate(start, (char *)end - (char *)start);
}
#endif
