# encoding=utf-8

import os
import sys
import argparse

parser = argparse.ArgumentParser(description="Normalize phonemes in MRP dataset")
parser.add_argument("--map", default="./decode_map_48-39/phones.60-48-39.map", help="The map file")
parser.add_argument("--to", default="48", help="Specify phoneme set for mapping (48 or 39)")
parser.add_argument("--src", default='./data_prepare/train/phn_text', help="Source file for mapping")
parser.add_argument("--tgt", default='./data_prepare/train/48_text', help="Target file after mapping")

def main():
    args = parser.parse_args()
    if not os.path.exists(args.map) or not os.path.exists(args.src):
        print("Map file or source file does not exist!")
        sys.exit(1)
        
    map_dict = {}
    with open(args.map) as f:
        for line in f:
            line = line.strip().split('\t')
            if args.to == "60-48":
                map_dict[line[0]] = line[1] if len(line) > 1 else ""
            elif args.to == "60-39": 
                map_dict[line[0]] = line[2] if len(line) > 2 else ""
            elif args.to == "48-39":
                map_dict[line[1]] = line[2] if len(line) == 3 else ""
            else:
                print(f"Phoneme set '{args.to}' is not supported")
                sys.exit(1)
    
    with open(args.src, 'r') as rf, open(args.tgt, 'w') as wf:
        for line in rf:
            line = line.strip().split(' ')
            uttid, utt_phonemes = line[0], line[1:]
            mapped_phonemes = [map_dict.get(phn, phn) for phn in utt_phonemes if phn in map_dict]
            wf.write(f"{uttid} {' '.join(mapped_phonemes)}\n")

if __name__ == "__main__":
    main()

