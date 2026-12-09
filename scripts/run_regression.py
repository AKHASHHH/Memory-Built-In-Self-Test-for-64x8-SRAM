#!/usr/bin/env python3
"""Reproducible four-state RTL, fault campaign, checker-sensitivity and GLS runs."""
import argparse
import collections
import csv
import json
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from generate_traces import operations

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
BUILD = ROOT / 'build'
BUILD.mkdir(exist_ok=True)
IVERILOG = os.environ.get('IVERILOG', 'iverilog')
VVP = os.environ.get('VVP', 'vvp')
RTL = Path('sim/mbist_rtl.f').read_text().splitlines()

def run(command, name, expected_pass=True, timeout=240):
    result = subprocess.run([str(x) for x in command], text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=timeout)
    Path(f'build/{name}.log').write_text(result.stdout)
    if expected_pass and (result.returncode or '@@@FAIL' in result.stdout or 'FATAL:' in result.stdout):
        raise RuntimeError(f'{name} failed: see build/{name}.log\n{result.stdout[-1500:]}')
    return result

def simulate(name, top, sources, defines=(), args=()):
    exe = f'build/{name}.vvp'
    run([IVERILOG, '-g2012', *['-D'+d for d in defines], '-s', top, '-o', exe,
         *sources], name+'_compile')
    result=run([VVP, exe, *args], name)
    if '@@@PASS' not in result.stdout:
        raise RuntimeError(f'{name}: missing pass marker')
    print(f'PASS {name}')
    return result.stdout

def traces():
    for march, name in ((False,'patterns'),(True,'march')):
        Path(f'build/{name}.hex').write_text(''.join(
            f'{(int(w)<<14)|(a<<8)|d:04x}\n' for w,a,d in operations(march)))

def mutation_checks():
    source=Path('rtl/mbist_engine.sv').read_text()
    mutations={
        'skip_address': ('mem_addr+1\'b1', 'mem_addr+2\'d2'),
        'wrong_background': ('0: background[b] = b%2 != 0;', '0: background[b] = 0;'),
        'missing_detection': ('if (!op_write && compare_enable', "if (1'b0 && !op_write && compare_enable"),
        'early_completion': ('march ? phase==5 : phase==11', 'march ? phase==4 : phase==11'),
        'lost_sticky_fail': ('else begin done<=1; state<=IDLE; end', 'else begin done<=1; fail<=0; state<=IDLE; end'),
    }
    outcomes={}
    for name,(old,new) in mutations.items():
        if source.count(old)!=1: raise RuntimeError(f'nonunique mutation {name}')
        path=f'build/mut_{name}.sv'
        Path(path).write_text(source.replace(old,new))
        files=[path if x=='rtl/mbist_engine.sv' else x for x in RTL if x!='rtl/sram_64x8.sv']
        exe=f'build/mut_{name}.vvp'
        run([IVERILOG,'-g2012','-DFAULT_MODEL','-s','tb_mbist_top','-o',exe,*files,
             'tb/models/sram_64x8_fault.sv','tb/tb_mbist_top.sv'], 'mut_'+name+'_compile')
        result=run([VVP,exe,'+SMOKEFAULT'],'mut_'+name,expected_pass=False)
        if result.returncode==0 or 'FATAL:' not in result.stdout:
            raise RuntimeError(f'mutation survived: {name}')
        outcomes[name]='detected'
        print(f'PASS mutation {name} detected')
    return outcomes

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--full',action='store_true',help='include all 4,222 injected-fault cases')
    p.add_argument('--gls',action='store_true',help='synthesize generic netlist and run functional GLS')
    p.add_argument('--sva',action='store_true',help='also run Verilator concurrent assertions')
    p.add_argument('--record',action='store_true',help='write tracked results; requires all checks')
    a=p.parse_args()
    if a.record and not (a.full and a.gls and a.sva): p.error('--record requires --full --gls --sva')
    traces()
    summary={'utc_date':datetime.now(timezone.utc).date().isoformat(),'tests':{}}
    for top in ('tb_mbist_counter','tb_mbist_controller','tb_mbist_pattern_generator',
                'tb_mbist_comparator','tb_mbist_mux','tb_sram_64x8'):
        simulate(top,top,[*RTL,f'tb/{top}.sv'])
        summary['tests'][top]='passed'
    simulate('rtl_clean','tb_mbist_top',[*RTL,'tb/tb_mbist_top.sv'])
    fault_sources=[x for x in RTL if x!='rtl/sram_64x8.sv']+['tb/models/sram_64x8_fault.sv','tb/tb_mbist_top.sv']
    log=simulate('fault_campaign','tb_mbist_top',fault_sources,('FAULT_MODEL',),
                 ('+CAMPAIGN',) if a.full else ('+SMOKEFAULT',))
    rows=[line.split(',')[1:] for line in log.splitlines() if line.startswith('CASE,')]
    totals=collections.defaultdict(lambda: {'injected':0,'detected':0})
    for alg,kind,address,bit,seed,detected,ops,cycles in rows:
        if int(kind):
            item=totals[f'{"march_c_minus" if int(alg) else "six_patterns"}/'+
                        {'1':'stuck_at','2':'stuck_at','3':'transition','4':'transition','5':'address_alias'}[kind]]
            item['injected']+=1;item['detected']+=int(detected)
    summary['fault_campaign']=dict(totals)
    summary['fault_free_runs']=sum(int(r[1])==0 for r in rows)
    summary['algorithm_checks']={'six_patterns':{'operations':768,'cycles':1536,'reads_per_address':6,'writes_per_address':6},
                                 'march_c_minus':{'operations':640,'cycles':1280,'reads_per_address':5,'writes_per_address':5}}
    summary['tests']['rtl_clean']='passed'
    summary['checker_mutations']=mutation_checks()
    if a.gls:
        yosys=os.environ.get('YOSYS','yosys')
        command='read_verilog -sv rtl/mbist_engine.sv rtl/sram_64x8.sv rtl/mbist_top.sv; synth -top mbist_top; check -assert; stat; write_verilog -noattr build/mbist_generic.v'
        run([yosys,'-Q','-T','-l','build/synthesis.log','-p',command],'synthesis',timeout=300)
        if not Path('build/mbist_generic.v').exists(): raise RuntimeError('missing synthesized netlist')
        simulate('gls','tb_mbist_top',['build/mbist_generic.v','tb/tb_mbist_top.sv'],('GLS',))
        summary['tests']['generic_synthesis_and_functional_gls']='passed'
    if a.sva:
        verilator=os.environ.get('VERILATOR','verilator')
        run([verilator,'--binary','--timing','--assert','-Wno-fatal','-CFLAGS','-std=c++20','-MAKEFLAGS','CFG_CXXFLAGS_PCH_I=-include',
             '-DENABLE_SVA','-DFAULT_MODEL','--top-module','tb_mbist_top','--Mdir','build/obj_sva',
             '-o','sim_sva',*fault_sources[:-1],'tb/mbist_properties.sv',fault_sources[-1]],'sva_compile',timeout=300)
        log=run(['build/obj_sva/sim_sva','+CAMPAIGN' if a.full else '+SMOKEFAULT'],'sva',timeout=180)
        if '@@@PASS' not in log.stdout: raise RuntimeError('SVA run missing pass marker')
        summary['tests']['concurrent_sva']={'assertions_enabled':12,'result':'passed',
                                          'scope':'Verilator simulation, not formal proof'}
        print('PASS concurrent SVA')
    def version(cmd):
        r=subprocess.run(cmd,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        return r.stdout.splitlines()[0]
    summary['tools']={'iverilog':version([IVERILOG,'-V'])}
    if a.gls: summary['tools']['yosys']=version([os.environ.get('YOSYS','yosys'),'-V'])
    if a.sva: summary['tools']['verilator']=version([os.environ.get('VERILATOR','verilator'),'--version'])
    Path('build/summary.json').write_text(json.dumps(summary,indent=2)+'\n')
    with Path('build/fault_results.csv').open('w') as f:
        w=csv.writer(f);w.writerow(['march','fault_kind','address','bit','seed','detected','operations','cycles']);w.writerows(rows)
    if a.record:
        Path('results').mkdir(exist_ok=True)
        for name in ('summary.json','fault_results.csv'):
            shutil.copyfile('build/'+name,'results/'+name)
        shutil.copyfile('build/mbist_generic.v','results/mbist_generic.v')
        manifest={str(p):hashlib.sha256(p.read_bytes()).hexdigest()
                  for folder in ('rtl','tb','scripts','sim','synth')
                  for p in sorted(Path(folder).rglob('*'))
                  if p.is_file() and '__pycache__' not in p.parts}
        Path('results/source_sha256.json').write_text(json.dumps(manifest,indent=2)+'\n')
        print('Recorded summary, fault cases, generic netlist, and source fingerprints')
    print('ALL REQUESTED CHECKS PASSED')
if __name__=='__main__':
    try: main()
    except (RuntimeError,subprocess.TimeoutExpired) as error:
        print(error,file=sys.stderr);sys.exit(1)
