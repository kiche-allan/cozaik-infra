#!/bin/bash
# ============================================================================
# TTPython Cluster — Quick Reference & Setup
# ============================================================================
# Save this at your repo root. Run commands from WSL.
# ============================================================================

# ======================== CLUSTER IPS ========================
# edge0:   159.65.31.18    (1 vCPU, London, Shared)
# edge1:   159.65.19.149   (1 vCPU, London, Shared)
# edge2:   134.209.178.31  (1 vCPU, London, Shared)
# mid0:    159.65.24.36    (2 vCPU, London, Shared)
# mid1:    139.59.174.8    (2 vCPU, London, Shared)
# mid2:    165.232.104.191 (2 vCPU, London, Shared)
# cloud0:  167.99.203.239  (4 vCPU, London, Dedicated CPU-Optimized)
# cloud1:  139.59.184.183  (4 vCPU, London, Dedicated CPU-Optimized)
# cloud2:  167.99.201.87   (4 vCPU, London, Dedicated CPU-Optimized)

# SSH key: ~/.ssh/ttpython_cluster

# ======================== SSH LOGIN ========================
# Terminal 1 (RTM — runs on cloud0):
#   ssh -i ~/.ssh/ttpython_cluster root@167.99.203.239
#
# Terminal 2 (cloud0 device):
#   ssh -i ~/.ssh/ttpython_cluster root@167.99.203.239
#
# Terminal 3 (cloud1 device):
#   ssh -i ~/.ssh/ttpython_cluster root@139.59.184.183
#
# Terminal 4 (cloud2 device):
#   ssh -i ~/.ssh/ttpython_cluster root@167.99.201.87
#
# Terminal 5 (mid0 device):
#   ssh -i ~/.ssh/ttpython_cluster root@159.65.24.36
#
# Terminal 6 (mid1 device):
#   ssh -i ~/.ssh/ttpython_cluster root@139.59.174.8
#
# Terminal 7 (mid2 device):
#   ssh -i ~/.ssh/ttpython_cluster root@165.232.104.191
#
# Terminal 8 (edge0 device):
#   ssh -i ~/.ssh/ttpython_cluster root@159.65.31.18
#
# Terminal 9 (edge1 device):
#   ssh -i ~/.ssh/ttpython_cluster root@159.65.19.149
#
# Terminal 10 (edge2 device):
#   ssh -i ~/.ssh/ttpython_cluster root@134.209.178.31

SSH_KEY="$HOME/.ssh/ttpython_cluster"

# device_id -> ip, in cluster_c6_9node_do.yaml order
declare -A CLUSTER_IPS=(
    [edge0]="159.65.31.18"
    [edge1]="159.65.19.149"
    [edge2]="134.209.178.31"
    [mid0]="159.65.24.36"
    [mid1]="139.59.174.8"
    [mid2]="165.232.104.191"
    [cloud0]="167.99.203.239"
    [cloud1]="139.59.184.183"
    [cloud2]="167.99.201.87"
)
CLUSTER_ORDER="edge0 edge1 edge2 mid0 mid1 mid2 cloud0 cloud1 cloud2"

# ======================== QUICK CONNECTIVITY CHECK ========================
check_cluster() {
    echo "Checking cluster connectivity..."
    for name in $CLUSTER_ORDER; do
        ip="${CLUSTER_IPS[$name]}"
        printf "  %-7s (%s): " "$name" "$ip"
        ping -c 1 -W 2 "$ip" 2>/dev/null | grep "time=" | awk '{print $7}' || echo "UNREACHABLE"
    done
}

# ======================== PUSH CODE TO ALL VMS ========================
push_code() {
    echo "Pushing code to all VMs..."
    for name in $CLUSTER_ORDER; do
        ip="${CLUSTER_IPS[$name]}"
        echo "  → $name ($ip)"
        rsync -avz --quiet \
            -e "ssh -i $SSH_KEY -o StrictHostKeyChecking=no" \
            --exclude='*.pdf' --exclude='*.docx' --exclude='*.pickle' \
            --exclude='*.png' --exclude='riot/' --exclude='.git/' \
            --exclude='__pycache__/' --exclude='runtime_logs/' \
            --exclude='evals/results/' \
            ./ root@$ip:~/ttpython/
    done
    echo "Done."
}

# ======================== PUSH PICKLES TO RTM (cloud0) ========================
push_pickles() {
    echo "Pushing pickles to cloud0 (RTM)..."
    scp -i "$SSH_KEY" ./output/*.pickle root@${CLUSTER_IPS[cloud0]}:~/ttpython/output/
    echo "Done."
}

# ======================== PUSH MAPPINGS TO RTM (cloud0) ========================
push_mappings() {
    echo "Pushing mappings to cloud0 (RTM)..."
    scp -i "$SSH_KEY" -r evals/runtime_mappings/* root@${CLUSTER_IPS[cloud0]}:~/ttpython/mappings/
    echo "Done."
}

# ======================== COLLECT LOGS FROM ALL VMS ========================
collect_logs() {
    mkdir -p runtime_logs
    echo "Collecting runtime logs..."
    for name in $CLUSTER_ORDER; do
        ip="${CLUSTER_IPS[$name]}"
        echo "  ← $name ($ip)"
        scp -i "$SSH_KEY" root@$ip:~/ttpython/runtime_log_*.jsonl ./runtime_logs/ 2>/dev/null
    done
    # Also grab local logs
    mv runtime_log_*.jsonl ./runtime_logs/ 2>/dev/null
    echo "Logs in ./runtime_logs/:"
    ls -la runtime_logs/*.jsonl 2>/dev/null || echo "  (none found)"
}

# ======================== COLLECT SQ TIMING LOGS FROM ALL VMS ========================
collect_sq_timing() {
    run_label="${1:?usage: collect_sq_timing <run_label>}"
    mkdir -p sq_timing_results
    echo "Collecting sq_timing_${run_label}.jsonl from all VMs..."
    for name in $CLUSTER_ORDER; do
        ip="${CLUSTER_IPS[$name]}"
        echo "  ← $name ($ip)"
        scp -i "$SSH_KEY" \
            root@$ip:~/ttpython/sq_timing_${run_label}.jsonl \
            ./sq_timing_results/from_${name}.jsonl 2>/dev/null
    done
    echo "Files in ./sq_timing_results/:"
    ls -la sq_timing_results/*.jsonl 2>/dev/null || echo "  (none found)"
}

# ======================== CLEAN UP BETWEEN RUNS ========================
cleanup_cluster() {
    for name in $CLUSTER_ORDER; do
        ip="${CLUSTER_IPS[$name]}"
        ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no root@$ip "\
            pkill -9 -f 'runrtm.py|runens.py' 2>/dev/null; \
            fuser -k 9000/udp 9000/tcp 9002/udp 9002/tcp 2>/dev/null; \
            rm -f ~/ttpython/runtime_log_*.jsonl ~/ttpython/sq_timing_*.jsonl; \
            true"
    done
}

# ======================== COMPILE ALL WORKLOADS ========================
compile_all() {
    DEPLOYMENT=${1:-evals/deployments/cluster_c6_9node_do.yaml}
    echo "Compiling all workloads with deployment: $DEPLOYMENT"
    for WL in eval_etl eval_stats eval_pred eval_train eval_city eval_taxi eval_grid eval_fit; do
        echo "  Compiling $WL..."
        python compile.py evals/workloads/${WL}.py -o ./output/ -g --deployment $DEPLOYMENT 2>&1 | grep "SQs analyzed\|Compilation successful"
    done
    echo "Done."
}

# ======================== USAGE ========================
# Source this file, then call functions:
#   source cluster.sh
#   check_cluster
#   push_code
#   compile_all
#   push_pickles
#   push_mappings
#   collect_logs
#   collect_sq_timing <run_label>
#   cleanup_cluster
