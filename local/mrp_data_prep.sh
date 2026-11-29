#!/bin/bash

if [ $# -ne 2 ]; then
   echo "Usage: mrp_data_prep.sh <timit_dir> <phoneme_map>"
   exit 1
fi

# Arguments
timit_dir='/home/daniel/Datasets/MRP/MRP0.5'
phoneme_map='60-39'
map_file='conf/phones.60-48-39.map'
prepare_dir="data/mrp/0.5"
conf_dir=`pwd`/conf
tmpdir=`pwd`/tmp

# Directories for train and test data
train_dir="${prepare_dir}/train"
test_dir="${prepare_dir}/test"
val_dir="${prepare_dir}/val"
mkdir -p $train_dir $test_dir $val_dir $tmpdir

# Function to process each split (train or test)
process_split() {
  local split=$1
  local out_dir=$2

  echo "Processing $split data..."

  # Find .wav files and generate wav.scp with utterance IDs
  find $timit_dir/$split -iname '*.wav' > $tmpdir/${split}_wav.flist
  sed -e 's:.*/\(.*\)/\(.*\).wav$:\1_\2:' $tmpdir/${split}_wav.flist > $tmpdir/${split}_uttids
  paste -d" " $tmpdir/${split}_uttids $tmpdir/${split}_wav.flist | sort -k1,1 > $out_dir/wav.scp

  # Process word and phoneme transcriptions
  for file_type in txt phn; do
    find $timit_dir/$split -iname "*.$file_type" > $tmpdir/${split}_${file_type}.flist
    sed -e 's:.*/\(.*\)/\(.*\).'$file_type'$:\1_\2:' $tmpdir/${split}_${file_type}.flist > $tmpdir/${split}_${file_type}.uttids

    if [ "$file_type" == "txt" ]; then
      # Generate word_text with space-separated words for each utterance
      while read -r uttid file; do
        if [ -f "$file" ]; then
          transcript=$(cat "$file" | tr '\n' ' ' | sed 's: *$::')
          echo "$uttid $transcript"
        fi
      done < <(paste $tmpdir/${split}_${file_type}.uttids $tmpdir/${split}_${file_type}.flist) | sort -k1,1 > $out_dir/word_text
    elif [ "$file_type" == "phn" ]; then
      # Adjusted to parse phoneme text without timestamps
      # Generate phn_text with space-separated phonemes for each utterance
      while read -r uttid file; do
        if [ -f "$file" ]; then
          phonemes=$(cat "$file" | tr '\n' ' ' | sed 's: *$::')
          echo "$uttid $phonemes"
        fi
      done < <(paste $tmpdir/${split}_${file_type}.uttids $tmpdir/${split}_${file_type}.flist) | sort -k1,1 > $out_dir/transcript_phn_text
    
    
      # Normalize phonemes using normalize_phone.py
      python local/normalize_mrp_phone.py --map $map_file --to $phoneme_map --src $out_dir/transcript_phn_text --tgt $out_dir/phn_text

      
    fi
  done
    #generate text labels
  # Create lists for speakers and utterances if required
  awk '{print $1}' $out_dir/wav.scp | awk -F"_" '{print $1}' | sort -u > $out_dir/spk_list
  awk '{print $1}' $out_dir/wav.scp | sort -u > $out_dir/utt_list
}

# Process train and test splits
process_split "train" $train_dir
process_split "test" $test_dir
process_split "val" $val_dir

# Clean up
rm -rf $tmpdir

echo "Data preparation completed successfully."

