#!/usr/bin/env python3
"""Specification-level bus traces; no DUT states or counter encoding used."""
from pathlib import Path

def operations(march):
    if not march:
        for data in (0xAA, 0x55, 0xF0, 0x0F, 0x00, 0xFF):
            for write in (True, False):
                for address in range(64):
                    yield write, address, data
    else:
        elements = (
            (range(64), ((True, 0),)),
            (range(64), ((False, 0), (True, 255))),
            (range(64), ((False, 255), (True, 0))),
            (range(63, -1, -1), ((False, 0), (True, 255))),
            (range(63, -1, -1), ((False, 255), (True, 0))),
            (range(64), ((False, 0),)),
        )
        for addresses, steps in elements:
            for address in addresses:
                for write, data in steps:
                    yield write, address, data

if __name__ == '__main__':
    Path('build').mkdir(exist_ok=True)
    for march, name in ((False, 'patterns'), (True, 'march')):
        trace = list(operations(march))
        Path(f'build/{name}.hex').write_text(''.join(
            f'{(int(w)<<14)|(a<<8)|d:04x}\n' for w,a,d in trace))
