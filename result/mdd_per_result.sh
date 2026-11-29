#!/bin/bash

# Step 1: Compute PER
compute-wer --text --mode=present ark:human_seq ark:hyp > per

# Extract and print PER value
per_value=$(grep '%WER' per | awk '{print $2}')
echo "Phoneme Error Rate (PER): $per_value%"

# Step 2: Compute Recall and Precision
# Note: Sequence only has 39 phonemes, no 'sil'
align-text ark:ref ark:human_seq ark,t:- | utils/scoring/wer_per_utt_details.pl > ref_human_detail
align-text ark:human_seq ark:hyp ark,t:- | utils/scoring/wer_per_utt_details.pl > human_our_detail
align-text ark:ref ark:hyp ark,t:- | utils/scoring/wer_per_utt_details.pl > ref_our_detail

python utils/scoring/ins_del_sub_cor_analysis.py

# Clean up temporary files
rm -rf ref_human_detail human_our_detail ref_our_detail

