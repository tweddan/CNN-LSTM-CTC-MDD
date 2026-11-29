#!/bin/bash

if [ $# -ne 2 ]; then
   echo "Need directory of MRP dataset and phoneme map file!"
   exit 1;
fi

conf_dir=`pwd`/conf
prepare_dir=`pwd`/data/mrp
map_file=$conf_dir/phones.60-48-39.map
phoneme_map=$2

. path.sh
sph2pipe=$KALDI_ROOT/tools/sph2pipe_v2.5/sph2pipe
if [ ! -x $sph2pipe ]; then
   echo "Could not find (or execute) the sph2pipe program at $sph2pipe";
   exit 1;
fi

# Modify according to the dataset structure
train_dir=train
test_dir=test

tmpdir=`pwd`/tmp
mkdir -p $tmpdir $prepare_dir

# Loop for both train and test sets
for x in train test; do
  dataset_dir=${train_dir}
  [ "$x" == "test_mrp" ] && dataset_dir=${test_dir}

  if [ ! -d $prepare_dir/$x ]; then
      mkdir -p $prepare_dir/$x
  fi

  # Only use si & sx voices, adjust to find .wav files and create file lists
  find $1/$dataset_dir -iname '*.wav' > $tmpdir/${x}_sph.flist

  # Generate unique utterance IDs (SpeakerID_UtteranceID) without repeating the SpeakerID
  sed -e 's:.*/\(.*\)/\(.*\).wav$:\1_\2 \0:i' $tmpdir/${x}_sph.flist > $tmpdir/${x}_sph.uttids

  # Create wav.scp with adjusted naming format
  paste -d" " $tmpdir/${x}_sph.uttids $tmpdir/${x}_sph.flist | sort -k1,1 > $prepare_dir/$x/wav.scp
  awk '{printf("%s %s\n", $1, $2);}' < $prepare_dir/$x/wav.scp > $prepare_dir/$x/wav_sph.scp

  # Create utt2spk file using unique speaker ID for each utterance
  awk '{print $1, substr($1, 1, index($1, "_")-1)}' $tmpdir/${x}_sph.uttids > $prepare_dir/$x/utt2spk

  # Generate transcriptions for wrd and phn files
  for y in wrd phn; do
    find $1/$dataset_dir -iname '*.'$y'' > $tmpdir/${x}_txt.flist
    sed -e 's:.*/\(.*\)/\(.*\).'$y'$:\1_\2:i' $tmpdir/${x}_txt.flist > $tmpdir/${x}_txt.uttids
    
    # Process each transcription file to remove newline between phonemes
    while read line; do
        [ -f $line ] || { echo "Cannot find transcription file '$line'"; exit 1; }
        tr '\n' ' ' < "$line" | sed -e 's: *$:\n:'
    done < $tmpdir/${x}_txt.flist > $tmpdir/${x}_txt.trans

    # Pair utterance IDs with transcription text
    paste -d" " $tmpdir/${x}_txt.uttids $tmpdir/${x}_txt.trans | sort -k1,1 > $tmpdir/${x}.trans
    cat $tmpdir/${x}.trans | sort > $prepare_dir/$x/${y}_text || exit 1;

    # Apply phoneme mapping if it's a phoneme file
    if [ $y == phn ]; then 
        cp $prepare_dir/$x/${y}_text $prepare_dir/$x/${y}_text.tmp
        python local/normalize_phone.py --map $map_file --to $phoneme_map --src $prepare_dir/$x/${y}_text.tmp --tgt $prepare_dir/$x/${y}_text
        rm -f $prepare_dir/$x/${y}_text.tmp
        cp $prepare_dir/$x/${y}_text $prepare_dir/$x/transcript_${y}_text
    fi
  done
done

rm -rf $tmpdir
echo "Data preparation succeeded"
