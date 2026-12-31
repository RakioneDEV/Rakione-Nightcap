/* Stand-ins for two GPL libraries that GTK pulls in and Nightcap never uses:
 * JBIG-KIT (libtiff: JBIG-compressed TIFF images) and LZO (cairo's script
 * interpreter: compressed debug scripts). Written from the callers' needs, no
 * code of either library. Every operation fails, which the callers handle. */

#ifdef STUB_JBIG
#define JBIG_INVALID 0x60
void jbg_dec_init(void* s) { (void)s; }
void jbg_dec_free(void* s) { (void)s; }
int jbg_dec_in(void* s, unsigned char* data, unsigned long len, unsigned long* used) {
  (void)s; (void)data; (void)len;
  if (used) *used = 0;
  return JBIG_INVALID;
}
unsigned char* jbg_dec_getimage(const void* s, int plane) { (void)s; (void)plane; return 0; }
unsigned long jbg_dec_getsize(const void* s) { (void)s; return 0; }
int jbg_newlen(unsigned char* data, unsigned long len) { (void)data; (void)len; return JBIG_INVALID; }
const char* jbg_strerror(int error) { (void)error; return "JBIG is not supported in this build"; }
void jbg_enc_init(void* s, unsigned long x, unsigned long y, int planes, unsigned char** p,
                  void (*out)(unsigned char*, unsigned long, void*), void* file) {
  (void)s; (void)x; (void)y; (void)planes; (void)p; (void)out; (void)file;
}
void jbg_enc_out(void* s) { (void)s; }
void jbg_enc_free(void* s) { (void)s; }
#endif

#ifdef STUB_LZO
#define LZO_FAILED (-1)
int lzo2a_decompress(const unsigned char* in, unsigned long len, unsigned char* out,
                     unsigned long* out_len, void* work) {
  (void)in; (void)len; (void)out; (void)work;
  if (out_len) *out_len = 0;
  return LZO_FAILED;
}
int lzo2a_999_compress(const unsigned char* in, unsigned long len, unsigned char* out,
                       unsigned long* out_len, void* work) {
  return lzo2a_decompress(in, len, out, out_len, work);
}
#endif
