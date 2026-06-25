% ================================================================
%  4G LTE Network Simulator — MATLAB Version
%  Modified from 5G NR to 4G LTE Standards (3GPP Rel-12/13)
%  Components: Channel Model | eNodeB | UE | EPC | SON
%  Run: >> FourGeneration_LTE_Simulation
% ================================================================

function FourGeneration_LTE_Simulation()
    clc;
    fprintf('======================================================\n');
    fprintf('   4G LTE NETWORK SIMULATOR - MATLAB\n');
    fprintf('   Components: Channel | eNodeB | UE | EPC | SON\n');
    fprintf('======================================================\n\n');

    rng(339);  % Random seed 

    % -------------------------------------------------------
    %  KHOI TAO eNodeB (Macro & Micro)
    % -------------------------------------------------------
    % Tram Macro (2.6 GHz, BW=20 MHz, 4x4 MIMO, SCS=15 kHz)
    enbs = [];
    enbs = addENodeB(enbs, 0, [0,   0,   30], false, 2.6, 20.0, 4, 4);
    enbs = addENodeB(enbs, 1, [500, 0,   30], false, 2.6, 20.0, 4, 4);
    enbs = addENodeB(enbs, 2, [250, 433, 30], false, 2.6, 20.0, 4, 4);
    enbs = addENodeB(enbs, 3, [750, 433, 30], false, 2.6, 20.0, 4, 4);

    % Tram Micro (1.8 GHz, BW=10 MHz, 2x2 MIMO, SCS=15 kHz)
    enbs = addENodeB(enbs, 4, [250, 200, 10], true,  1.8, 10.0, 2, 2);
    enbs = addENodeB(enbs, 5, [500, 300, 10], true,  1.8, 10.0, 2, 2);

    % -------------------------------------------------------
    %  KHOI TAO UE (QCI 1, 9, 5)
    % -------------------------------------------------------
    ues = [];
    ue_id = 0;
    % QCI 9 (Video/eMBB equivalent), QCI 1 (Voice/URLLC equivalent), QCI 5 (IoT/mMTC equivalent)
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [0,   0,   0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [500, 0,   0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [250, 433, 0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [750, 433, 0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [250, 200, 0],  80, 20, 8,  2);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [500, 300, 0],  80, 20, 8,  2); %#ok<ASGLU>

    % -------------------------------------------------------
    %  CHAY MO PHONG 2000 ms, buoc 1 ms (1 TTI trong LTE = 1ms)
    % -------------------------------------------------------
    runSimulation(enbs, ues, 2000.0, 1.0);
end

% ================================================================
%  TAO eNodeB
% ================================================================
function enbs = addENodeB(enbs, id, pos, is_micro, freq_GHz, bw_MHz, tx_ant, rx_ant)
    enb.id          = id;
    enb.pos         = pos;
    enb.is_micro    = is_micro;     % true = Micro (UMi), false = Macro (UMa)
    enb.freq_GHz    = freq_GHz;
    enb.bw_MHz      = bw_MHz;
    enb.scs_kHz     = 15.0;         % 4G LTE fixed SCS = 15 kHz
    enb.tx_ant      = tx_ant;
    enb.rx_ant      = rx_ant;
    enb.tx_power_dBm = 46.0 - 10*is_micro; % Macro 46dBm, Micro 36dBm
    % LTE RB Calculation: BW / (SCS * 12 subcarriers)
    enb.n_rb        = max(6, floor(bw_MHz * 1000 / (enb.scs_kHz * 12))); 
    enb.rb_ue       = -ones(1, enb.n_rb);
    % QoS max limits (mapping slices to QCI capacities)
    enb.qci_max_ues  = [50, 20, 1000];   % [QCI9, QCI1, QCI5]
    enb.qci_cur_ues  = [0,  0,  0];
    enb.connected_ues  = [];
    enb.ue_qci_map   = containers.Map('KeyType','int32','ValueType','int32');
    enbs = [enbs, enb];
end

% ================================================================
%  TAO UE XUNG QUANH MOT DIEM
% ================================================================
function [ues, ue_id] = addUEsAroundPoint(ues, ue_id, center, radius, n_qci9, n_qci1, n_qci5)
    % 1=QCI9 (Video), 2=QCI1 (Voice), 3=QCI5 (IoT)
    qcis = [ones(1,n_qci9)*1, ones(1,n_qci1)*2, ones(1,n_qci5)*3];
    for q = qcis
        angle = rand() * 2 * pi;
        r     = rand() * radius;
        pos   = [center(1) + r*cos(angle), center(2) + r*sin(angle), 1.5];
        ue    = makeUE(ue_id, pos, q);
        ues   = [ues, ue]; %#ok<AGROW>
        ue_id = ue_id + 1;
    end
end

function ue = makeUE(id, pos, qci_type)
    ue.id           = id;
    ue.pos          = pos;
    ue.qci          = qci_type;   % 1=QCI9, 2=QCI1, 3=QCI5
    ue.state        = 0;          % 0=IDLE, 1=CONNECTED, 2=HANDOVER
    ue.serving_enb  = -1;
    ue.vel          = [(rand()-0.5)*30, (rand()-0.5)*30, 0]; % ±15 m/s
    ue.sinr_dB      = 0;
    ue.rsrp_dBm     = -120;
    ue.cqi          = 1;
    ue.throughput   = 0;
    ue.packets_tx   = 0;
    ue.packets_rx   = 0;
    ue.total_delay  = 0;
    switch qci_type
        case 1  % QCI 9 (Video / Best Effort)
            ue.tx_power_dBm = 23.0;
            ue.tx_ant = 2; ue.rx_ant = 2;
            ue.pkt_size = 1400;
            ue.category = 'Cat-4 ';
        case 2  % QCI 1 (Conversational Voice / Low Latency)
            ue.tx_power_dBm = 23.0;
            ue.tx_ant = 2; ue.rx_ant = 2;
            ue.pkt_size = 50;
            ue.category = 'Cat-6 ';
        case 3  % QCI 5 (IoT)
            ue.tx_power_dBm = 14.0;
            ue.tx_ant = 1; ue.rx_ant = 1;
            ue.pkt_size = 20;
            ue.category = 'Cat-M1';
    end
end

% ================================================================
%  VONG LAP MO PHONG CHINH
% ================================================================
function runSimulation(enbs, ues, duration_ms, step_ms)
    fprintf('[SIM] Bat dau mo phong: %.0f ms, buoc %.1f ms (LTE TTI)\n', duration_ms, step_ms);
    fprintf('[SIM] So eNodeB: %d  So UE: %d\n\n', numel(enbs), numel(ues));

    [enbs, ues] = initialAttach(enbs, ues);

    current_time    = 0;
    total_handovers = 0;
    qos_violations  = 0;
    total_delivered = 0;
    total_delay_ms  = 0;
    throughput_hist = zeros(1, ceil(duration_ms/step_ms));
    hist_idx        = 0;

    n_steps         = ceil(duration_ms / step_ms);
    report_interval = max(1, floor(n_steps / 10));

    tic;
    step_count = 0;

    while current_time < duration_ms
        current_time = current_time + step_ms;
        step_count   = step_count + 1;

        % 1. Di chuyen UE
        ues = moveUEs(ues, step_ms / 1000.0);

        % 2. Lap lich tai eNodeB (Proportional Fair)
        enbs = scheduleAll(enbs, ues);

        % 3. Cap nhat chat luong kenh
        for u = 1:numel(ues)
            if ues(u).state == 1
                e_idx = findENBidx(enbs, ues(u).serving_enb);
                if e_idx > 0
                    cq = computeChannelQuality(enbs(e_idx), ues(u), true);
                    ues(u).sinr_dB   = cq.sinr_dB;
                    ues(u).rsrp_dBm  = cq.rsrp_dBm;
                    ues(u).cqi       = cq.cqi;
                    ues(u).throughput = cq.throughput_Mbps;
                end
            end
        end

        % 4. Handover & SON Load Balancing (moi 20 ms)
        if mod(current_time, 20.0) < step_ms
            [enbs, ues, n_ho] = evaluateHandovers(enbs, ues);
            total_handovers = total_handovers + n_ho;
            [enbs, ues, n_lb] = loadBalance(enbs, ues);
            total_handovers = total_handovers + n_lb;
        end

        % 5. Sinh goi tin va tinh do tre (EPC Processing)
        for u = 1:numel(ues)
            if ues(u).state ~= 1, continue; end
            pkt_rate = qciPacketRate(ues(u).qci);
            num_pkts = poissrnd(pkt_rate * step_ms);
            for pk = 1:num_pkts % <--- FIX HERE: Changed from ~1:num_pkts to pk = 1:num_pkts
                radio_delay = computeRadioDelay(ues(u).sinr_dB);
                core_delay  = qciCoreDelay(ues(u).qci); % EPC Delay
                delay_ms    = radio_delay + core_delay;
                ues(u).packets_tx  = ues(u).packets_tx + 1;
                ues(u).packets_rx  = ues(u).packets_rx + 1;
                ues(u).total_delay = ues(u).total_delay + delay_ms;
                total_delivered    = total_delivered + 1;
                total_delay_ms     = total_delay_ms + delay_ms;
                max_lat = maxLatency(ues(u).qci);
                if delay_ms > max_lat
                    qos_violations = qos_violations + 1;
                end
            end
        end

        % 6. Thu thap throughput
        hist_idx = hist_idx + 1;
        total_tput = 0;
        for u = 1:numel(ues)
            if ues(u).state == 1
                total_tput = total_tput + ues(u).throughput;
            end
        end
        throughput_hist(hist_idx) = total_tput;

        % 7. Bao cao
        if mod(step_count, report_interval) == 0
            printProgressReport(current_time, duration_ms, enbs, ues, ...
                throughput_hist(1:hist_idx), total_handovers, qos_violations);
        end
    end

    wall_sec = toc;
    printFinalReport(enbs, ues, throughput_hist(1:hist_idx), ...
        total_delivered, total_delay_ms, total_handovers, ...
        qos_violations, current_time, wall_sec);

    plotResults(throughput_hist(1:hist_idx), step_ms, enbs, ues);
end 

% ================================================================
%  MO HINH KENH VO TUYEN 4G LTE (3GPP TR 36.814 / 36.942)
% ================================================================

function pl = pathLoss_dB(dist_m, is_micro, los)
    if dist_m < 1.0, dist_m = 1.0; end
    if is_micro % UMi (Urban Micro)
        if los
            pl = 22.4 + 35.3 * log10(dist_m);
        else
            pl = 35.3 * log10(dist_m) + 22.4 + 21.3;
        end
    else % UMa (Urban Macro - 2.6 GHz baseline)
        if los
            pl = 15.3 + 37.6 * log10(dist_m);
        else
            pl = 15.3 + 37.6 * log10(dist_m) + 15.0; % NLoS offset
        end
    end
end

function sf = shadowFading_dB(is_micro, los)
    if is_micro
        sigma = 3.5 + 4.2*(~los);   % 3.5 LoS, 7.7 NLoS
    else
        sigma = 4.0 + 6.0*(~los);   % 4.0 LoS, 10.0 NLoS
    end
    sf = sigma * randn();
end

function ff = fastFading_dB(los)
    if los
        K_dB = 9.0;
        K  = 10^(K_dB/10);
        s2 = 1 / (2*(K+1));
        mu = sqrt(K/(K+1));
        re = mu + sqrt(s2)*randn();
        im = sqrt(s2)*randn();
        r  = sqrt(re^2 + im^2);
        ff = -20*log10(max(r, 1e-12));
    else
        re = randn(); im = randn();
        r  = sqrt(re^2 + im^2) / sqrt(2);
        ff = -20*log10(max(r, 1e-12));
    end
end

function noise = noisePower_dBm(bw_MHz)
    nf_dB   = 7.0; % Typical LTE UE noise figure
    noise_W = 1.38e-23 * 290.0 * bw_MHz * 1e6;
    noise   = 10*log10(noise_W) + 30.0 + nf_dB;
end

function sinr = computeSINR_dB(tx_power_dBm, pl, sf, ff, interf_dBm, noise_dBm)
    rx_dBm     = tx_power_dBm - pl - sf - ff;
    sig_lin    = 10^(rx_dBm/10);
    int_lin    = 10^(interf_dBm/10);
    noi_lin    = 10^(noise_dBm/10);
    sinr_lin   = sig_lin / (int_lin + noi_lin);
    sinr       = 10*log10(max(sinr_lin, 1e-12));
end

function se = spectralEfficiency(sinr_dB, mod_order)
    sinr_lin = 10^(sinr_dB/10);
    shannon  = log2(1 + sinr_lin);
    se       = min(shannon * 0.75, mod_order);
end

function m = selectMCS(sinr_dB)
    if     sinr_dB >= 25.0, m = 6;   % 64QAM 
    elseif sinr_dB >= 18.0, m = 4;   % 16QAM
    elseif sinr_dB >= 10.0, m = 2;   % QPSK
    else,                   m = 1;   % QPSK rate 1/3
    end
end

function cqi = cqiFromSINR(sinr_dB)
    sinr_table = [-6.5,-4.5,-2.5,-0.5,1.5,3.5,5.5,7.5,...
                   9.5,11.5,13.5,15.5,17.5,19.5,21.5];
    cqi = 1;
    for i = 15:-1:1
        if sinr_dB >= sinr_table(i)
            cqi = i;
            return;
        end
    end
end

function rsrp = rsrpFromRx(rx_dBm, bw_MHz, num_rb)
    rb_power = rx_dBm - 10*log10(num_rb);
    rsrp     = rb_power - 10*log10(12);
end

function gain = mimoGain_dB(tx_ant, rx_ant, sinr_dB)
    layers = min(4, min(tx_ant, rx_ant)); % LTE-A max 4 layers
    div_gain = 10*log10(layers);
    bf_gain  = 10*log10(tx_ant);
    if sinr_dB > 15.0
        gain = div_gain;
    else
        gain = bf_gain * 0.5;
    end
end

% ================================================================
%  TINH CHAT LUONG KENH CHO MOT UE
% ================================================================
function cq = computeChannelQuality(enb, ue, add_interference)
    dist_m = norm(enb.pos - ue.pos);
    los    = (dist_m < 300.0);

    pl     = pathLoss_dB(dist_m, enb.is_micro, los);
    sf     = shadowFading_dB(enb.is_micro, los);
    ff     = fastFading_dB(los);
    mimo   = mimoGain_dB(enb.tx_ant, ue.rx_ant, 0.0);

    noise_dBm = noisePower_dBm(enb.bw_MHz);
    if add_interference
        n_alloc = sum(enb.rb_ue >= 0);
        load    = n_alloc / enb.n_rb;
        interf_dBm = -100.0 + load * 10.0;
    else
        interf_dBm = -150.0;
    end

    sinr_dB  = computeSINR_dB(enb.tx_power_dBm, pl, sf, ff - mimo, interf_dBm, noise_dBm);
    rx_dBm   = enb.tx_power_dBm - pl - sf - ff + mimo;
    rsrp     = rsrpFromRx(rx_dBm, enb.bw_MHz, enb.n_rb);

    cqi_val  = cqiFromSINR(sinr_dB);
    mcs      = selectMCS(sinr_dB);
    se       = spectralEfficiency(sinr_dB, mcs);

    n_alloc_ue = sum(enb.rb_ue == ue.id);
    if n_alloc_ue == 0, n_alloc_ue = 1; end
    rb_bw_MHz = enb.scs_kHz * 12 / 1000; % 180 kHz per RB
    tput_Mbps = n_alloc_ue * rb_bw_MHz * se;

    cq.sinr_dB      = sinr_dB;
    cq.rsrp_dBm     = rsrp;
    cq.rsrq_dB      = rsrp - noise_dBm;
    cq.cqi          = cqi_val;
    cq.throughput_Mbps = tput_Mbps;
end

% ================================================================
%  CAC THU TINH DI CHUYEN, KET NOI, LAP LICH, HANDOVER
% ================================================================
function [enbs, ues] = initialAttach(enbs, ues)
    fprintf('\n[SIM] Dang ket noi UE vao mang LTE...\n');
    attached = 0;
    for u = 1:numel(ues)
        best_enb_idx = -1;
        best_rsrp    = -1000;
        for e = 1:numel(enbs)
            cq = computeChannelQuality(enbs(e), ues(u), false);
            if cq.rsrp_dBm > best_rsrp
                best_rsrp    = cq.rsrp_dBm;
                best_enb_idx = e;
            end
        end
        if best_enb_idx > 0
            qci_idx = ues(u).qci;
            if enbs(best_enb_idx).qci_cur_ues(qci_idx) < enbs(best_enb_idx).qci_max_ues(qci_idx)
                enbs(best_enb_idx).qci_cur_ues(qci_idx) = enbs(best_enb_idx).qci_cur_ues(qci_idx) + 1;
                enbs(best_enb_idx).connected_ues(end+1)  = ues(u).id;
                enbs(best_enb_idx).ue_qci_map(int32(ues(u).id)) = int32(qci_idx);
                ues(u).state       = 1;
                ues(u).serving_enb = enbs(best_enb_idx).id;
                attached = attached + 1;
            end
        end
    end
    fprintf('[SIM] %d/%d UEs da ket noi\n', attached, numel(ues));
end

function enbs = scheduleAll(enbs, ues)
    for e = 1:numel(enbs)
        enbs(e).rb_ue = -ones(1, enbs(e).n_rb);
        active_ids = [];
        for u = 1:numel(ues)
            if ues(u).state == 1 && ues(u).serving_enb == enbs(e).id
                active_ids(end+1) = u; %#ok<AGROW>
            end
        end
        if isempty(active_ids), continue; end

        n_active  = numel(active_ids);
        rb_per_ue = max(1, floor(enbs(e).n_rb / n_active));

        pf_metrics = zeros(1, n_active);
        sinr_vals  = zeros(1, n_active);
        for k = 1:n_active
            u = active_ids(k);
            cq = computeChannelQuality(enbs(e), ues(u), false);
            avg_rate   = max(ues(u).throughput, 0.001);
            inst_rate  = cq.throughput_Mbps;
            pf_metrics(k) = inst_rate / avg_rate;
            if ues(u).qci == 2  % QCI 1 (Voice) uu tien cao
                pf_metrics(k) = pf_metrics(k) * 3.0;
            end
            sinr_vals(k) = cq.sinr_dB;
        end

        [~, order] = sort(pf_metrics, 'descend');
        rb_idx = 1;
        for ki = 1:n_active
            k   = order(ki);
            u   = active_ids(k);
            if ki == 1
                n_rb = min(rb_per_ue + mod(enbs(e).n_rb, n_active), enbs(e).n_rb - rb_idx + 1);
            else
                n_rb = min(rb_per_ue, enbs(e).n_rb - rb_idx + 1);
            end
            for i = 0:n_rb-1
                if rb_idx + i <= enbs(e).n_rb
                    enbs(e).rb_ue(rb_idx + i) = ues(u).id;
                end
            end
            rb_idx = rb_idx + n_rb;
            if rb_idx > enbs(e).n_rb, break; end
        end
    end
end

function ues = moveUEs(ues, dt_s)
    for u = 1:numel(ues)
        ues(u).pos(1) = ues(u).pos(1) + ues(u).vel(1) * dt_s;
        ues(u).pos(2) = ues(u).pos(2) + ues(u).vel(2) * dt_s;
    end
end

function [enbs, ues, n_ho] = evaluateHandovers(enbs, ues)
    A3_OFFSET = 3.0;  % dB
    n_ho = 0;
    for u = 1:numel(ues)
        if ues(u).state ~= 1, continue; end
        src_idx = findENBidx(enbs, ues(u).serving_enb);
        if src_idx <= 0, continue; end

        src_cq   = computeChannelQuality(enbs(src_idx), ues(u), true);
        best_rsrp = src_cq.rsrp_dBm;
        best_idx  = src_idx;

        for e = 1:numel(enbs)
            if enbs(e).id == ues(u).serving_enb, continue; end
            % 4G Intra-frequency handover only
            if enbs(e).is_micro ~= enbs(src_idx).is_micro, continue; end 
            
            cq = computeChannelQuality(enbs(e), ues(u), true);
            if cq.rsrp_dBm > best_rsrp + A3_OFFSET
                best_rsrp = cq.rsrp_dBm;
                best_idx  = e;
            end
        end

        if best_idx ~= src_idx
            qci_idx = ues(u).qci;
            if enbs(best_idx).qci_cur_ues(qci_idx) < enbs(best_idx).qci_max_ues(qci_idx)
                enbs(best_idx).qci_cur_ues(qci_idx) = enbs(best_idx).qci_cur_ues(qci_idx) + 1;
                enbs(best_idx).connected_ues(end+1) = ues(u).id;
                enbs(best_idx).ue_qci_map(int32(ues(u).id)) = int32(qci_idx);
                
                enbs(src_idx).qci_cur_ues(qci_idx) = enbs(src_idx).qci_cur_ues(qci_idx) - 1;
                enbs(src_idx).connected_ues = enbs(src_idx).connected_ues(enbs(src_idx).connected_ues ~= ues(u).id);
                enbs(src_idx).rb_ue(enbs(src_idx).rb_ue == ues(u).id) = -1;
                if isKey(enbs(src_idx).ue_qci_map, int32(ues(u).id))
                    remove(enbs(src_idx).ue_qci_map, int32(ues(u).id));
                end
                ues(u).serving_enb = enbs(best_idx).id;
                n_ho = n_ho + 1;
            end
        end
    end
end

function [enbs, ues, n_lb] = loadBalance(enbs, ues)
    LOAD_THRESHOLD = 0.85;
    n_lb = 0;
    for e = 1:numel(enbs)
        n_alloc = sum(enbs(e).rb_ue >= 0);
        load_e  = n_alloc / enbs(e).n_rb;
        if load_e < LOAD_THRESHOLD, continue; end

        target_idx = -1;
        min_load   = 1.0;
        for e2 = 1:numel(enbs)
            if e2 == e, continue; end
            if enbs(e2).is_micro ~= enbs(e).is_micro, continue; end
            n2 = sum(enbs(e2).rb_ue >= 0);
            l2 = n2 / enbs(e2).n_rb;
            if l2 < min_load
                min_load   = l2;
                target_idx = e2;
            end
        end
        if target_idx <= 0 || min_load > 0.7, continue; end

        for u = 1:numel(ues)
            if ues(u).serving_enb == enbs(e).id && ...
               ues(u).state == 1 && ues(u).qci == 1 % QCI 9 (Video)
                qci_idx = 1;
                if enbs(target_idx).qci_cur_ues(qci_idx) < enbs(target_idx).qci_max_ues(qci_idx)
                    enbs(target_idx).qci_cur_ues(qci_idx) = enbs(target_idx).qci_cur_ues(qci_idx) + 1;
                    enbs(target_idx).connected_ues(end+1) = ues(u).id;
                    enbs(e).qci_cur_ues(qci_idx) = enbs(e).qci_cur_ues(qci_idx) - 1;
                    enbs(e).connected_ues = enbs(e).connected_ues(enbs(e).connected_ues ~= ues(u).id);
                    enbs(e).rb_ue(enbs(e).rb_ue == ues(u).id) = -1;
                    ues(u).serving_enb = enbs(target_idx).id;
                    n_lb = n_lb + 1;
                    break;
                end
            end
        end
    end
end

% ================================================================
%  CAC HAM PHU TRO QCI & DELAY
% ================================================================
function idx = findENBidx(enbs, enb_id)
    idx = -1;
    for e = 1:numel(enbs)
        if enbs(e).id == enb_id
            idx = e;
            return;
        end
    end
end

function r = qciPacketRate(qci)
    switch qci
        case 1, r = 0.1;     % QCI 9 (Video)
        case 2, r = 0.05;    % QCI 1 (VoIP: 20ms packets -> 50 pkts/s)
        case 3, r = 0.001;   % QCI 5 (IoT)
        otherwise, r = 0.05;
    end
end

function d = qciCoreDelay(qci)
    switch qci
        case 1, d = 10.0;    % EPC delay for Video
        case 2, d = 2.0;     % EPC delay optimized for Voice
        case 3, d = 50.0;    % EPC delay for IoT
        otherwise, d = 10.0;
    end
end

function d = computeRadioDelay(sinr_dB)
    if     sinr_dB > 20.0, retx = 1.0;
    elseif sinr_dB > 10.0, retx = 1.5;
    elseif sinr_dB >  0.0, retx = 2.5;
    else,                  retx = 4.0;
    end
    d = 1.0 * retx; % LTE TTI = 1ms
end

function lat = maxLatency(qci)
    switch qci
        case 1, lat = 300.0;   % QCI 9 
        case 2, lat = 100.0;   % QCI 1 (VoIP strict delay)
        case 3, lat = 10000.0; % QCI 5 
        otherwise, lat = 300.0;
    end
end

% ================================================================
%  IN BAO CAO TIEN DO & CUOI
% ================================================================
function printProgressReport(t, dur, enbs, ues, tput_hist, n_ho, n_qos)
    fprintf('\n--- T=%.1f ms  (%.0f%%) ---\n', t, t/dur*100);
    fprintf('eNodeBs:\n');
    for e = 1:numel(enbs)
        n_alloc = sum(enbs(e).rb_ue >= 0);
        load    = n_alloc / enbs(e).n_rb;
        if enbs(e).is_micro, cell_str = 'Micro  ';
        else, cell_str = 'Macro  '; end
        fprintf('  eNB %2d  [%s]  %.1f GHz  %.0f MHz BW  %d*%d MIMO  Load:%.0f%%  RBs:%d/%d  UEs:%d\n', ...
            enbs(e).id, cell_str, enbs(e).freq_GHz, enbs(e).bw_MHz, ...
            enbs(e).tx_ant, enbs(e).rx_ant, load*100, n_alloc, enbs(e).n_rb, numel(enbs(e).connected_ues));
    end
    fprintf('UE mau (8 dau):\n');
    shown = 0;
    state_names = {'IDLE','CONNECTED','HANDOVER'};
    for u = 1:numel(ues)
        s = min(ues(u).state + 1, 3);
        fprintf('  UE %3d [%s] QCI:%d State:%-11s eNB:%2d  SINR:%6.1f dB  RSRP:%7.1f dBm  Tput:%7.2f Mbps\n', ...
            ues(u).id, ues(u).category, ues(u).qci, state_names{s}, ues(u).serving_enb, ...
            ues(u).sinr_dB, ues(u).rsrp_dBm, ues(u).throughput);
        shown = shown + 1;
        if shown >= 8
            fprintf('  ... (%d UE khac)\n', numel(ues) - 8);
            break;
        end
    end
    n = min(numel(tput_hist), 100);
    avg_tput = mean(tput_hist(end-n+1:end));
    fprintf('Tong throughput TB: %.2f Mbps | Handover: %d | Vi pham QoS: %d\n', avg_tput, n_ho, n_qos);
end

function printFinalReport(enbs, ues, tput_hist, total_delivered, total_delay_ms, ...
                          total_handovers, qos_violations, sim_time_ms, wall_sec)
    fprintf('\n======================================================\n');
    fprintf('              KET QUA MO PHONG 4G LTE                 \n');
    fprintf('======================================================\n');

    avg_tput  = mean(tput_hist);
    peak_tput = max(tput_hist);
    avg_delay = 0;
    if total_delivered > 0, avg_delay = total_delay_ms / total_delivered; end

    fprintf('HIEU NANG MANG:\n');
    fprintf('  Throughput trung binh he thong : %8.2f Mbps\n', avg_tput);
    fprintf('  Throughput dinh               : %8.2f Mbps\n', peak_tput);
    fprintf('  Tong goi tin da chuyen (EPC)   : %8d\n',       total_delivered);
    fprintf('  Tre trung binh E2E             : %8.2f ms\n',  avg_delay);
    qos_pct = 0;
    if total_delivered > 0, qos_pct = 100.0*qos_violations/total_delivered; end
    fprintf('  Vi pham QoS                    : %8d (%.2f%%)\n', qos_violations, qos_pct);
    fprintf('  Tong so handover (SON)         : %8d\n', total_handovers);
    fprintf('  Tan suat handover              : %8.2f /s\n', total_handovers/(sim_time_ms/1000));

    fprintf('\nTHONG KE THEO QCI:\n');
    qci_names = {'QCI-9(Video)', 'QCI-1(VoIP)', 'QCI-5(IoT)'};
    for qi = 1:3
        tput_sum = 0; ue_cnt = 0;
        for u = 1:numel(ues)
            if ues(u).qci == qi
                tput_sum = tput_sum + ues(u).throughput;
                ue_cnt   = ue_cnt + 1;
            end
        end
        fprintf('  %-14s : %3d UEs  Throughput: %7.2f Mbps\n', qci_names{qi}, ue_cnt, tput_sum);
    end

    fprintf('\nThoi gian mo phong: %.2f s thuc / %.0f ms sim\n', wall_sec, sim_time_ms);
    fprintf('Ho so tang toc: %.0fx\n', (sim_time_ms/1000)/wall_sec);
    fprintf('======================================================\n\n');
end

% ================================================================
%  VE DO THI KET QUA
% ================================================================
function plotResults(tput_hist, step_ms, enbs, ues)
    t_axis = (1:numel(tput_hist)) * step_ms;

    figure('Name','4G LTE Simulation Results','NumberTitle','off','Position',[100 100 1200 800]);

    subplot(2,3,1);
    plot(t_axis, tput_hist, 'b-', 'LineWidth', 1.2);
    xlabel('Thoi gian (ms)'); ylabel('Throughput (Mbps)');
    title('Throughput He Thong LTE'); grid on;

    subplot(2,3,2);
    sinr_vals = [ues.sinr_dB];
    histogram(sinr_vals, 20, 'FaceColor', [0.2 0.6 0.8]);
    xlabel('SINR (dB)'); ylabel('So UE');
    title('Phan Phoi SINR'); grid on;

    subplot(2,3,3);
    loads = zeros(1, numel(enbs));
    enb_ids = zeros(1, numel(enbs));
    for e = 1:numel(enbs)
        n_alloc  = sum(enbs(e).rb_ue >= 0);
        loads(e) = n_alloc / enbs(e).n_rb * 100;
        enb_ids(e) = enbs(e).id;
    end
    bar(enb_ids, loads, 'FaceColor', [0.8 0.4 0.2]);
    xlabel('eNodeB ID'); ylabel('Tai RB (%)');
    title('Tai Tai Cac eNodeB'); grid on; ylim([0 100]);

    subplot(2,3,4);
    qci_names = {'QCI 9','QCI 1','QCI 5'};
    qci_tput  = zeros(1,3);
    for qi = 1:3
        for u = 1:numel(ues)
            if ues(u).qci == qi
                qci_tput(qi) = qci_tput(qi) + ues(u).throughput;
            end
        end
    end
    bar(1:3, qci_tput, 'FaceColor', [0.3 0.7 0.4]);
    set(gca,'XTickLabel', qci_names);
    ylabel('Throughput (Mbps)'); title('Throughput Theo QCI'); grid on;

    subplot(2,3,5);
    rsrp_vals = [ues.rsrp_dBm];
    n_show = min(50, numel(rsrp_vals));
    bar(1:n_show, rsrp_vals(1:n_show), 'FaceColor', [0.6 0.3 0.7]);
    xlabel('UE Index'); ylabel('RSRP (dBm)');
    title(sprintf('RSRP (50 UE dau / %d)', numel(ues))); grid on;

    subplot(2,3,6);
    hold on;
    colors = {[1 0.2 0.2], [0.2 0.7 0.2], [0.2 0.2 1]};
    qci_labels = {'QCI 9 (Video)','QCI 1 (VoIP)','QCI 5 (IoT)'};
    plotted = [false false false];
    for u = 1:numel(ues)
        qi = ues(u).qci;
        if ~plotted(qi)
            plot(ues(u).pos(1), ues(u).pos(2), 'o', 'Color', colors{qi}, ...
                'MarkerFaceColor', colors{qi}, 'DisplayName', qci_labels{qi}, 'MarkerSize', 4);
            plotted(qi) = true;
        else
            plot(ues(u).pos(1), ues(u).pos(2), 'o', 'Color', colors{qi}, ...
                'MarkerFaceColor', colors{qi}, 'HandleVisibility', 'off', 'MarkerSize', 4);
        end
    end
    for e = 1:numel(enbs)
        if ~enbs(e).is_micro
            plot(enbs(e).pos(1), enbs(e).pos(2), '^k', 'MarkerSize', 10, ...
                'MarkerFaceColor','k', 'DisplayName', sprintf('Macro eNB%d', enbs(e).id));
        else
            plot(enbs(e).pos(1), enbs(e).pos(2), 'sk', 'MarkerSize', 10, ...
                'MarkerFaceColor','y', 'DisplayName', sprintf('Micro eNB%d', enbs(e).id));
        end
    end
    legend('Location','best','FontSize',7);
    xlabel('X (m)'); ylabel('Y (m)');
    title('Vi Tri UE va eNodeB'); grid on; axis equal;
    hold off;

    sgtitle('Ket Qua Mo Phong 4G LTE (3GPP Rel-12) - MATLAB', 'FontSize', 13, 'FontWeight', 'bold');
end
