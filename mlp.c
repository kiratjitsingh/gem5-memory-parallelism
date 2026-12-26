/* Controlled memory-level parallelism benchmark, x86/Linux.
*/
#include <stdint.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef USE_M5OPS
#include <gem5/m5ops.h>
#endif

typedef struct { uint32_t next; uint8_t padding[60]; } Node;
_Static_assert(sizeof(Node) == 64, "One node per cache line");

static uint32_t state = 0x12345678u;
static uint32_t rnd(void) {
    state ^= state << 13; state ^= state >> 17; state ^= state << 5;
    return state;
}

static uint32_t chase(const volatile Node *a, unsigned chains,
                      uint64_t loads, const uint32_t start[4],
                      uint32_t end[4]) {
    uint32_t p0=start[0], p1=start[1], p2=start[2], p3=start[3];
    /* Each loop body contains four volatile memory reads.
    Different chains have no data dependency on one another. */

    switch (chains) {
    case 1:
        for(uint64_t i=0;i<loads;i+=4) {
            p0=a[p0].next; p0=a[p0].next;
            p0=a[p0].next; p0=a[p0].next;
        }
        break;
    case 2:
        for(uint64_t i=0;i<loads;i+=4) {
            p0=a[p0].next; p1=a[p1].next;
            p0=a[p0].next; p1=a[p1].next;
        }
        break;
    case 4:
        for(uint64_t i=0;i<loads;i+=4) {
            p0=a[p0].next; p1=a[p1].next;
            p2=a[p2].next; p3=a[p3].next;
        }
        break;
    }
    end[0]=p0; end[1]=p1; end[2]=p2; end[3]=p3;
    return p0 ^ p1 ^ p2 ^ p3;
}

int main(int argc,char **argv) {
    unsigned chains=argc>1?(unsigned)strtoul(argv[1],NULL,10):1;
    unsigned mib=argc>2?(unsigned)strtoul(argv[2],NULL,10):8;
    unsigned rounds=argc>3?(unsigned)strtoul(argv[3],NULL,10):2;
    if ((chains!=1 && chains!=2 && chains!=4) || !mib || mib>1024 || !rounds || rounds>10000) {
        fprintf(stderr,"Usage: %s {1|2|4} [footprint_MiB=8] [rounds=2]\n",argv[0]); return 1;
    }
    size_t bytes=(size_t)mib*1024*1024;
    uint32_t n=(uint32_t)(bytes/sizeof(Node));
    Node *a=aligned_alloc(64,bytes);
    uint32_t *perm=malloc((size_t)n*sizeof(*perm));
    if(!a || !perm) { free(a); free(perm); return 2; }
    memset(a,0,bytes);
    for(uint32_t i=0;i<n;i++) perm[i]=i;
    for(uint32_t i=n-1;i>0;i--) {
        uint32_t j=rnd()%(i+1), t=perm[i]; perm[i]=perm[j]; perm[j]=t;
    }
    uint32_t start[4]={0}, end[4]={0};
    uint32_t len=n/chains;
    for(unsigned c=0;c<chains;c++) {
        uint32_t base=c*len;
        start[c]=perm[base];
        for(uint32_t j=0;j<len;j++)
            a[perm[base+j]].next=perm[base+(j+1)%len];
    }
    free(perm);
    uint64_t loads=(uint64_t)n*rounds;
#ifdef USE_M5OPS
    m5_reset_stats(0,0);
#endif
    uint32_t checksum=chase(a,chains,loads,start,end);
#ifdef USE_M5OPS
    m5_dump_stats(0,0);
#endif
    for(unsigned c=0;c<chains;c++) {
        if(end[c]!=start[c]) { fprintf(stderr,"FAIL: chain %u did not wrap\n",c); free(a); return 3; }
    }
    printf("PASS chains=%u footprint_mib=%u rounds=%u loads=%" PRIu64 " checksum=%" PRIu32 "\n",
           chains,mib,rounds,loads,checksum);
    free(a);
    return 0;
}
