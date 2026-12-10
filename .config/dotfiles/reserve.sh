#!/bin/sh
# Print CPU|MEM|IO|snapshot. All values are reserve percentages or ?. The
# caller keeps the snapshot in memory; never wait for a second sample.
LC_ALL=C; export LC_ALL
previous=${1-}
case $(uname -s) in
  Linux)
    devices=' '
    for dev in /sys/block/*; do
      [ -d "$dev" ] || continue
      name=${dev##*/}
      case $name in loop*|ram*|zram*|dm-*|md*|sr*|fd*) continue;; esac
      devices="$devices$name "
    done
    awk -v devices="$devices" '
      FILENAME=="/proc/uptime" && FNR==1 { print "T", $1 }
      FILENAME=="/proc/stat" && $1=="cpu" && NF>=9 {
        total=0; for(i=2;i<=9;i++) total+=$i
        printf "C %.0f %.0f\n", total, $5+$6
      }
      FILENAME=="/proc/meminfo" && $1=="MemTotal:" { totalmem=$2 }
      FILENAME=="/proc/meminfo" && $1=="MemAvailable:" { available=$2; have=1 }
      FILENAME=="/proc/diskstats" && NF>=14 && index(devices," "$3" ") {
        printf "D %s %.0f\n", $3, $13
      }
      END { if(totalmem>0 && have) print "M", 100*available/totalmem }
    ' /proc/uptime /proc/stat /proc/meminfo /proc/diskstats 2>/dev/null
    ;;
  Darwin)
    # ps reports decaying per-process CPU estimates, not interval idle ticks.
    # IORegistry read/write time is a service-time proxy, not true busy time.
    printf 'T %s\n' "$(date +%s)"
    ncpu=$(/usr/sbin/sysctl -n hw.logicalcpu 2>/dev/null)
    /bin/ps -A -o %cpu= 2>/dev/null | awk -v n="$ncpu" '
      NF==1 && $1 ~ /^[0-9]+([.][0-9]+)?$/ { sum+=$1; seen++ }
      END { if(n>0 && seen) print "P", 100-sum/n }'
    bytes=$(/usr/sbin/sysctl -n hw.memsize 2>/dev/null)
    /usr/bin/vm_stat 2>/dev/null | awk -v bytes="$bytes" '
      NR==1 { for(i=1;i<=NF;i++) if($i=="of") page=$(i+1) }
      /^Pages free:/ { free=$NF+0; f=1 }
      /^Pages inactive:/ { inactive=$NF+0; a=1 }
      /^Pages speculative:/ { speculative=$NF+0 }
      END { if(bytes>0 && page>0 && f && a) print "M", 100*page*(free+inactive+speculative)/bytes }'
    /usr/sbin/ioreg -r -c IOBlockStorageDriver -d 1 -w0 2>/dev/null | awk '
      function number(s,k, x) {
        x=index(s,"\"" k "\"="); if(!x) return -1
        s=substr(s,x+length(k)+3); if(match(s,/^[0-9]+/)) return substr(s,RSTART,RLENGTH)+0
        return -1
      }
      /<class .*id 0x/ { id=""; if(match($0,/id 0x[0-9a-fA-F]+/)) id=substr($0,RSTART+3,RLENGTH-3) }
      /"Statistics"[[:space:]]*=/ && id!="" {
        r=number($0,"Total Time (Read)"); w=number($0,"Total Time (Write)")
        if(r>=0 && w>=0) printf "D %s %.0f\n", id, (r+w)/1000000
      }'
    ;;
esac | awk -v prev="$previous" '
  function percent(v) { if(v<0) v=0; if(v>100) v=100; return int(v+0.5) }
  BEGIN {
    cpu=mem=io="?"; n=split(prev,p," "); oldtime=p[1]+0; oldtotal=p[2]+0; oldidle=p[3]+0
    for(i=4;i<=n;i++) { split(p[i],a,"="); if(a[1]!="") old[a[1]]=a[2]+0 }
  }
  $1=="T" && $2>0 { t=$2 }
  $1=="C" { total=$2; idle=$3; if(oldtotal>0 && total>oldtotal && idle>=oldidle && idle-oldidle<=total-oldtotal) cpu=percent(100*(idle-oldidle)/(total-oldtotal)) }
  $1=="P" { cpu=percent($2) }
  $1=="M" { mem=percent($2) }
  $1=="D" {
    if($2 in seen) next; seen[$2]=1
    disks=disks sprintf(" %s=%.0f",$2,$3)
    if(t>oldtime && oldtime>0 && ($2 in old) && $3>=old[$2]) {
      v=percent(100-($3-old[$2])/(10*(t-oldtime)))
      if(io=="?" || v<io) io=v
    }
  }
  END { printf "%s|%s|%s|%.3f %.0f %.0f%s\n", cpu,mem,io,t,total,idle,disks }
'
