# Pictures kb*.png of the chapter "Hibakeresés: BASIC és gépi kód együtt": run with the EPBA repo test dir (kortest.py) and its env (EPHX built with -DENABLE_SDEXT, ROMS, CARD, MKSD, RAM=640, LG=hu)
import sys, os
sys.path.insert(0, '/tmp/epba/repo/test'); sys.argv = ['x']
import kortest as K
from kortest import R, P1
O = '/tmp/kor/shots'; os.makedirs(O, exist_ok=True)
def sh(r, n): r.w(10); r.shot('%s/%s.png' % (O, n)); print('shot', n, flush=True)
r = R('doc', {'KOD.BAS': P1}); r.vi(); r.type('5G'); r.w(20); sh(r, 'k1_vi')
r.type(':debug\n'); t = r.ba(); sh(r, 'k2_epba')
r.key(0x24); r.w(30); r.quick(); r.key(0x24); r.w(30); r.quick(); sh(r, 'k3_epba_step')
r.type('e'); r.see('V'); r.w(20); r.type('7G'); r.w(20); sh(r, 'k4_vi_usr')
r.type(':debug\n'); r.z80(); sh(r, 'k5_z80')
r.type('{F5}'); r.w(30); r.type('{F5}'); r.w(30); sh(r, 'k6_z80_step')
r.type('{F5}'); r.w(30); sh(r, 'k7_z80_ret')
r.e(); r.w(20); sh(r, 'k8_vi_back')
r.type(':debug\n'); t = r.ba(); sh(r, 'k9_epba_ctx')
r.key(0x24); r.w(30); r.quick(); sh(r, 'k10_epba_next')
r.type('a'); r.z80(); sh(r, 'k11_z80_from_epba')
r.type('{F5}{F5}{F5}'); r.w(30); r.e(0); t = r.ba(); sh(r, 'k12_epba_back')
r.type('e'); r.see('V'); r.w(20); r.type('9G'); r.w(20); r.type(':debug\n'); r.z80(); sh(r, 'k13_z80_m')
r.type('{F5}{F5}{F5}{F5}{F5}'); r.w(30); r.e(); r.type(':debug\n'); t = r.ba(); sh(r, 'k14_epba_m')
r.key(0x24); r.w(30); r.quick(); r.key(0x24); r.w(30); r.quick(); sh(r, 'k15_epba_v')
r.type('e'); r.see('V'); r.w(20); r.type('5G$x'); r.w(10); r.type('a5{ESC}'); r.w(20); r.type('8G:debug\n'); t = r.ba(); sh(r, 'k16_changed')
r.close()
