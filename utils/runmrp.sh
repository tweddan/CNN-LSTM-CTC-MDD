#!/bin/bash

# Load paths
. ./path.sh

stage=0
l2arctic_dir="/home/daniel/Datasets/L2Arctic" 
timit_dir='/home/daniel/Datasets/MRP/MRP0.5'
phoneme_map='60-39'
feat_dir='data/mrp/0.5'  # Directory to save feature data
feat_type='mfcc'     # Feature type: fbank, mfcc, spectrogram
config_file='conf/ctc_config.yaml'

if [ ! -z $1 ]; then
    stage=$1
fi

if [ $stage -le 0 ]; then
    echo "Step 0: Data Preparation ..."
    
    # Run data preparation script
    local/mrp_data_prep.sh $timit_dir $phoneme_map || exit 1
    
    # Generate phoneme units if preparation succeeded
    python3 steps/get_model_units.py $feat_dir/train/phn_text || exit 1
    python3 steps/get_model_units.py $feat_dir/test/phn_text || exit 1
    python3 steps/get_model_units.py $feat_dir/val/phn_text || exit 1
fi

if [ $stage -le 1 ]; then
    echo "Step 1: Feature Extraction..."
    steps/make_mrp_feat.sh $feat_type $feat_dir || exit 1;
fi

