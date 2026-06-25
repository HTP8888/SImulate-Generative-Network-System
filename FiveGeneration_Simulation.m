% ================================================================
%  5G NR Network Simulator — MATLAB Version
%  Chuyen tu C++ sang MATLAB
%  Tuong duong: Channel Model | gNB | UE | 5GC | RIC
%  Chay: >> FiveGeneration_Simulation
% ================================================================
function FiveGeneration_Simulation()
    clc;
    fprintf('======================================================\n');
    fprintf('   5G NR NETWORK SIMULATOR - MATLAB\n');
    fprintf('   Cac thanh phan: Channel | gNB | UE | 5GC | RIC\n');
    fprintf('======================================================\n\n');
    
    rng(339);  % Dat seed ngau nhien
    
    % --- Khoi tao gNodeB ---
    gnbs = [];
    gnbs = addGNodeB(gnbs, 0, [0,   0,   30], 'FR1', 3.5, 100.0, 30,  64,  64);
    gnbs = addGNodeB(gnbs, 1, [500, 0,   30], 'FR1', 3.5, 100.0, 30,  64,  64);
    gnbs = addGNodeB(gnbs, 2, [250, 433, 30], 'FR1', 3.5, 100.0, 30,  64,  64);
    gnbs = addGNodeB(gnbs, 3, [750, 433, 30], 'FR1', 3.5, 100.0, 30,  64,  64);
    gnbs = addGNodeB(gnbs, 4, [250, 200, 10], 'FR2', 28.0, 400.0, 120, 256, 256);
    gnbs = addGNodeB(gnbs, 5, [500, 300, 10], 'FR2', 28.0, 400.0, 120, 256, 256);
    
    % --- Khoi tao UE ---
    ues = [];
    ue_id = 0;
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [0,   0,   0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [500, 0,   0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [250, 433, 0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [750, 433, 0], 350, 15, 5, 10);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [250, 200, 0],  80, 20, 8,  2);
    [ues, ue_id] = addUEsAroundPoint(ues, ue_id, [500, 300, 0],  80, 20, 8,  2); %#ok<ASGLU>
    
    % --- Chay mo phong 2000 ms, buoc 1 ms ---
    runSimulation(gnbs, ues, 2000.0, 1.0);
end

% ================================================================
%  TAO gNodeB
% ================================================================
function gnbs = addGNodeB(gnbs, id, pos, band, freq_GHz, bw_MHz, scs_kHz, tx_ant, rx_ant)
    gnb.id            = id;
    gnb.pos           = pos;
    gnb.band          = band;        
    gnb.freq_GHz      = freq_GHz;
    gnb.bw_MHz        = bw_MHz;
    gnb.scs_kHz       = scs_kHz;
    gnb.tx_ant        = tx_ant;
    gnb.rx_ant        = rx_ant;
    
    % Random cong suat gNB trong khoang 43.0 - 46.0 dBm
    gnb.tx_power_dBm  = 43.0 + rand() * 3.0; 
    
    gnb.n_rb          = max(6, floor(bw_MHz * 1000 / (scs_kHz * 12)));
    gnb.rb_ue         = -ones(1, gnb.n_rb);
    gnb.slice_max_ues = [50, 20, 1000];
    gnb.slice_cur_ues = [0,  0,  0];
    gnb.connected_ues = [];
    gnb.ue_slice_map  = containers.Map('KeyType','int32','ValueType','int32');
    gnbs = [gnbs, gnb];
end

% ================================================================
%  TAO UE XUNG QUANH MOT DIEM
% ================================================================
function [ues, ue_id] = addUEsAroundPoint(ues, ue_id, center, radius, n_embb, n_urllc, n_mmtc)
    slices = [ones(1,n_embb)*1, ones(1,n_urllc)*2, ones(1,n_mmtc)*3];
    for k = 1:numel(slices)
        s     = slices(k);
        angle = rand() * 2 * pi;
        r     = rand() * radius;
        pos   = [center(1) + r*cos(angle), center(2) + r*sin(angle), 1.5];
        ue    = makeUE(ue_id, pos, s);
        ues   = [ues, ue]; %#ok<AGROW>
        ue_id = ue_id + 1;
    end
end

function ue = makeUE(id, pos, slice_type)
    ue.id           = id;
    ue.pos          = pos;
    ue.slice        = slice_type;   % 1=eMBB, 2=URLLC, 3=mMTC
    ue.state        = 0;            % 0=IDLE, 1=CONNECTED, 2=HANDOVER
    ue.serving_gnb  = -1;
    ue.vel          = [(rand()-0.5)*30, (rand()-0.5)*30, 0];
    ue.sinr_dB      = 0;
    ue.rsrp_dBm     = -120;
    ue.cqi          = 1;
    ue.throughput   = 0;
    ue.packets_tx   = 0;
    ue.packets_rx   = 0;
    ue.total_delay  = 0;
    
    switch slice_type
        case 1
            ue.tx_power_dBm = 21.0 + rand() * 4.0; % Random 21 - 25 dBm
            ue.tx_ant = 2; ue.rx_ant = 4;
            ue.pkt_size = 1400;
            ue.category = 'Cat-M ';
        case 2
            ue.tx_power_dBm = 18.0 + rand() * 4.0; % Random 18 - 22 dBm
            ue.tx_ant = 2; ue.rx_ant = 4;
            ue.pkt_size = 100;
            ue.category = 'Cat-NR';
        otherwise
            ue.tx_power_dBm = 12.0 + rand() * 4.0; % Random 12 - 16 dBm
            ue.tx_ant = 1; ue.rx_ant = 1;
            ue.pkt_size = 20;
            ue.category = 'NB-IoT';
    end
end

% ================================================================
%  VONG LAP MO PHONG CHINH
% ================================================================
function runSimulation(gnbs, ues, duration_ms, step_ms)
    fprintf('[SIM] Bat dau mo phong: %.0f ms, buoc %.1f ms\n', duration_ms, step_ms);
    fprintf('[SIM] So gNB: %d  So UE: %d\n\n', numel(gnbs), numel(ues));
    
    [gnbs, ues] = initialAttach(gnbs, ues);
    
    current_time    = 0;
    total_handovers = 0;
    qos_violations  = 0;
    total_delivered = 0;
    total_delay_ms  = 0;
    
    n_steps         = ceil(duration_ms / step_ms);
    throughput_hist = zeros(1, n_steps);
    hist_idx        = 0;
    report_interval = max(1, floor(n_steps / 10));
    step_count      = 0;
    
    tic;
    while current_time < duration_ms
        current_time = current_time + step_ms;
        step_count   = step_count + 1;
        
        ues = moveUEs(ues, step_ms / 1000.0);
        gnbs = scheduleAll(gnbs, ues);
        
        for u = 1:numel(ues)
            if ues(u).state == 1
                g_idx = findGNBidx(gnbs, ues(u).serving_gnb);
                if g_idx > 0
                    cq = computeChannelQuality(gnbs(g_idx), ues(u), true);
                    ues(u).sinr_dB    = cq.sinr_dB;
                    ues(u).rsrp_dBm   = cq.rsrp_dBm;
                    ues(u).cqi        = cq.cqi;
                    ues(u).throughput = cq.throughput_Mbps;
                end
            end
        end
        
        if mod(current_time, 20.0) < step_ms
            [gnbs, ues, n_ho] = evaluateHandovers(gnbs, ues);
            total_handovers   = total_handovers + n_ho;
            
            [gnbs, ues, n_lb] = loadBalance(gnbs, ues);
            total_handovers   = total_handovers + n_lb;
        end
        
        for u = 1:numel(ues)
            if ues(u).state ~= 1
                continue;
            end
            
            pkt_rate = slicePacketRate(ues(u).slice);
            num_pkts = poissrnd(pkt_rate * step_ms);
            
            for pkt_i = 1:num_pkts
                radio_delay        = computeRadioDelay(ues(u).sinr_dB);
                core_delay         = sliceCoreDelay(ues(u).slice);
                delay_ms           = radio_delay + core_delay;
                
                ues(u).packets_tx  = ues(u).packets_tx + 1;
                ues(u).packets_rx  = ues(u).packets_rx + 1;
                ues(u).total_delay = ues(u).total_delay + delay_ms;
                total_delivered    = total_delivered + 1;
                total_delay_ms     = total_delay_ms + delay_ms;
                
                if delay_ms > maxLatency(ues(u).slice)
                    qos_violations = qos_violations + 1;
                end
            end
        end
        
        hist_idx = hist_idx + 1;
        total_tput = 0;
        for u = 1:numel(ues)
            if ues(u).state == 1
                total_tput = total_tput + ues(u).throughput;
            end
        end
        throughput_hist(hist_idx) = total_tput;
        
        if mod(step_count, report_interval) == 0
            printProgressReport(current_time, duration_ms, gnbs, ues, ...
                throughput_hist(1:hist_idx), total_handovers, qos_violations);
        end
    end
    wall_sec = toc;
    
    printFinalReport(gnbs, ues, throughput_hist(1:hist_idx), ...
        total_delivered, total_delay_ms, total_handovers, ...
        qos_violations, current_time, wall_sec);
        
    plotResults(throughput_hist(1:hist_idx), step_ms, gnbs, ues);
end

% ================================================================
%  MO HINH KENH VO TUYEN
% ================================================================
function pl = pathLoss_dB(dist_m, freq_GHz, band, los)
    if dist_m < 1.0
        dist_m = 1.0;
    end
    if strcmp(band, 'FR1')
        d_BP = 4 * 25.0 * 1.5 * freq_GHz * 1e9 / 3e8;
        if los
            if dist_m <= d_BP
                pl = 28.0 + 22.0*log10(dist_m) + 20.0*log10(freq_GHz);
            else
                pl = 28.0 + 40.0*log10(dist_m) + 20.0*log10(freq_GHz) ...
                     - 9.0*log10(d_BP^2 + (25.0-1.5)^2);
            end
        else
            pl     = 13.54 + 39.08*log10(dist_m) + 20.0*log10(freq_GHz);
            pl_los = 28.0  + 22.0 *log10(dist_m) + 20.0*log10(freq_GHz);
            pl     = max(pl, pl_los);
        end
    else
        if los
            pl = 32.4 + 21.0*log10(dist_m) + 20.0*log10(freq_GHz);
        else
            pl = 38.3*log10(dist_m) + 17.30 + 24.9*log10(freq_GHz);
        end
    end
end

function sf = shadowFading_dB(band, los)
    if strcmp(band, 'FR1')
        if los
            sigma = 4.0;
        else
            sigma = 6.0;
        end
    else
        if los
            sigma = 4.0;
        else
            sigma = 8.6;
        end
    end
    sf = sigma * randn();
end

function ff = fastFading_dB(los)
    if los
        K_dB = 9.0;
        K    = 10^(K_dB/10);
        s2   = 1 / (2*(K+1));
        mu   = sqrt(K/(K+1));
        re   = mu + sqrt(s2)*randn();
        im   = sqrt(s2)*randn();
        r    = sqrt(re^2 + im^2);
        ff   = -20*log10(max(r, 1e-12));
    else
        re = randn();
        im = randn();
        r  = sqrt(re^2 + im^2) / sqrt(2);
        ff = -20*log10(max(r, 1e-12));
    end
end

function noise = noisePower_dBm(bw_MHz)
    % Random Noise Figure trong khoang 5.0 - 9.0 dB thay vi fix 7.0
    nf_dB   = 5.0 + rand() * 4.0; 
    noise_W = 1.38e-23 * 290.0 * bw_MHz * 1e6;
    noise   = 10*log10(noise_W) + 30.0 + nf_dB;
end

function sinr = computeSINR_dB(tx_power_dBm, pl, sf, ff, interf_dBm, noise_dBm)
    rx_dBm   = tx_power_dBm - pl - sf - ff;
    sig_lin  = 10^(rx_dBm/10);
    int_lin  = 10^(interf_dBm/10);
    noi_lin  = 10^(noise_dBm/10);
    sinr_lin = sig_lin / (int_lin + noi_lin);
    sinr     = 10*log10(max(sinr_lin, 1e-12));
end

function se = spectralEfficiency(sinr_dB, mod_order)
    sinr_lin = 10^(sinr_dB/10);
    shannon  = log2(1 + sinr_lin);
    se       = min(shannon * 0.75, mod_order);
end

function m = selectMCS(sinr_dB)
    if sinr_dB >= 25.0
        m = 8;
    elseif sinr_dB >= 18.0
        m = 6;
    elseif sinr_dB >= 10.0
        m = 4;
    else
        m = 2;
    end
end

function cqi = cqiFromSINR(sinr_dB)
    sinr_table = [-6.5,-4.5,-2.5,-0.5,1.5,3.5,5.5,7.5, ...
                   9.5,11.5,13.5,15.5,17.5,19.5,21.5];
    cqi = 1;
    for i = 15:-1:1
        if sinr_dB >= sinr_table(i)
            cqi = i;
            return;
        end
    end
end

function rsrp = rsrpFromRx(rx_dBm, bw_MHz, num_rb) %#ok<INUSL>
    rb_power = rx_dBm - 10*log10(num_rb);
    rsrp     = rb_power - 10*log10(12);
end

function gain = mimoGain_dB(tx_ant, rx_ant, sinr_dB)
    layers   = min(4, min(tx_ant, rx_ant));
    div_gain = 10*log10(layers);
    bf_gain  = 10*log10(tx_ant);
    if sinr_dB > 15.0
        gain = div_gain;
    else
        gain = bf_gain * 0.5;
    end
end

% ================================================================
%  TINH CHAT LUONG KENH
% ================================================================
function cq = computeChannelQuality(gnb, ue, add_interference)
    dist_m = norm(gnb.pos - ue.pos);
    los    = (dist_m < 300.0);
    pl     = pathLoss_dB(dist_m, gnb.freq_GHz, gnb.band, los);
    sf     = shadowFading_dB(gnb.band, los);
    ff     = fastFading_dB(los);
    mimo   = mimoGain_dB(gnb.tx_ant, ue.rx_ant, 0.0);
    noise_dBm = noisePower_dBm(gnb.bw_MHz);
    
    if add_interference
        n_alloc    = sum(gnb.rb_ue >= 0);
        load_val   = n_alloc / gnb.n_rb;
        interf_dBm = -100.0 + load_val * 10.0;
    else
        interf_dBm = -150.0;
    end
    
    sinr_dB = computeSINR_dB(gnb.tx_power_dBm, pl, sf, ff - mimo, interf_dBm, noise_dBm);
    rx_dBm  = gnb.tx_power_dBm - pl - sf - ff + mimo;
    rsrp    = rsrpFromRx(rx_dBm, gnb.bw_MHz, gnb.n_rb);
    cqi_val = cqiFromSINR(sinr_dB);
    mcs     = selectMCS(sinr_dB);
    se      = spectralEfficiency(sinr_dB, mcs);
    n_alloc_ue = sum(gnb.rb_ue == ue.id);
    
    if n_alloc_ue == 0
        n_alloc_ue = 1;
    end
    
    rb_bw_MHz  = gnb.scs_kHz * 12 / 1000;
    tput_Mbps  = n_alloc_ue * rb_bw_MHz * se;
    
    cq.sinr_dB       = sinr_dB;
    cq.rsrp_dBm      = rsrp;
    cq.rsrq_dB       = rsrp - noise_dBm;
    cq.cqi           = cqi_val;
    cq.throughput_Mbps = tput_Mbps;
end

% ================================================================
%  KET NOI BAN DAU
% ================================================================
function [gnbs, ues] = initialAttach(gnbs, ues)
    fprintf('\n[SIM] Dang ket noi UE vao mang...\n');
    attached = 0;
    for u = 1:numel(ues)
        best_gnb_idx = -1;
        best_rsrp    = -1000;
        for g = 1:numel(gnbs)
            cq = computeChannelQuality(gnbs(g), ues(u), false);
            if cq.rsrp_dBm > best_rsrp
                best_rsrp    = cq.rsrp_dBm;
                best_gnb_idx = g;
            end
        end
        if best_gnb_idx > 0
            si = ues(u).slice;
            if gnbs(best_gnb_idx).slice_cur_ues(si) < gnbs(best_gnb_idx).slice_max_ues(si)
                gnbs(best_gnb_idx).slice_cur_ues(si) = gnbs(best_gnb_idx).slice_cur_ues(si) + 1;
                gnbs(best_gnb_idx).connected_ues(end+1) = ues(u).id;
                gnbs(best_gnb_idx).ue_slice_map(int32(ues(u).id)) = int32(si);
                ues(u).state       = 1;
                ues(u).serving_gnb = gnbs(best_gnb_idx).id;
                attached = attached + 1;
            end
        end
    end
    fprintf('[SIM] %d/%d UEs da ket noi\n', attached, numel(ues));
end

% ================================================================
%  LAP LICH PROPORTIONAL FAIR
% ================================================================
function gnbs = scheduleAll(gnbs, ues)
    for g = 1:numel(gnbs)
        gnbs(g).rb_ue = -ones(1, gnbs(g).n_rb);
        active_ids = [];
        for u = 1:numel(ues)
            if ues(u).state == 1 && ues(u).serving_gnb == gnbs(g).id
                active_ids(end+1) = u; %#ok<AGROW>
            end
        end
        if isempty(active_ids)
            continue;
        end
        n_active  = numel(active_ids);
        rb_per_ue = max(1, floor(gnbs(g).n_rb / n_active));
        pf_metrics = zeros(1, n_active);
        sinr_vals  = zeros(1, n_active);
        
        for k = 1:n_active
            u  = active_ids(k);
            cq = computeChannelQuality(gnbs(g), ues(u), false);
            avg_rate      = max(ues(u).throughput, 0.001);
            pf_metrics(k) = cq.throughput_Mbps / avg_rate;
            if ues(u).slice == 2
                pf_metrics(k) = pf_metrics(k) * 3.0;
            end
            sinr_vals(k) = cq.sinr_dB;
        end
        
        [~, order] = sort(pf_metrics, 'descend');
        rb_idx = 1;
        for ki = 1:n_active
            k = order(ki);
            u = active_ids(k);
            if ki == 1
                n_rb = min(rb_per_ue + mod(gnbs(g).n_rb, n_active), gnbs(g).n_rb - rb_idx + 1);
            else
                n_rb = min(rb_per_ue, gnbs(g).n_rb - rb_idx + 1);
            end
            for rb_i = 0:n_rb-1
                if rb_idx + rb_i <= gnbs(g).n_rb
                    gnbs(g).rb_ue(rb_idx + rb_i) = ues(u).id;
                end
            end
            rb_idx = rb_idx + n_rb;
            if rb_idx > gnbs(g).n_rb
                break;
            end
        end
    end
end

% ================================================================
%  DI CHUYEN UE
% ================================================================
function ues = moveUEs(ues, dt_s)
    for u = 1:numel(ues)
        ues(u).pos(1) = ues(u).pos(1) + ues(u).vel(1) * dt_s;
        ues(u).pos(2) = ues(u).pos(2) + ues(u).vel(2) * dt_s;
    end
end

% ================================================================
%  HANDOVER (RIC A3 Event)
% ================================================================
function [gnbs, ues, n_ho] = evaluateHandovers(gnbs, ues)
    % A3_OFFSET dao dong tu 2.0 den 4.0 dB
    A3_OFFSET = 2.0 + rand() * 2.0; 
    n_ho = 0;
    
    for u = 1:numel(ues)
        if ues(u).state ~= 1
            continue;
        end
        src_idx = findGNBidx(gnbs, ues(u).serving_gnb);
        if src_idx <= 0
            continue;
        end
        
        src_cq    = computeChannelQuality(gnbs(src_idx), ues(u), true);
        best_rsrp = src_cq.rsrp_dBm;
        best_idx  = src_idx;
        
        for g = 1:numel(gnbs)
            if gnbs(g).id == ues(u).serving_gnb
                continue;
            end
            if ~strcmp(gnbs(g).band, gnbs(src_idx).band)
                continue;
            end
            cq = computeChannelQuality(gnbs(g), ues(u), true);
            if cq.rsrp_dBm > best_rsrp + A3_OFFSET
                best_rsrp = cq.rsrp_dBm;
                best_idx  = g;
            end
        end
        
        if best_idx ~= src_idx
            si = ues(u).slice;
            if gnbs(best_idx).slice_cur_ues(si) < gnbs(best_idx).slice_max_ues(si)
                gnbs(best_idx).slice_cur_ues(si)      = gnbs(best_idx).slice_cur_ues(si) + 1;
                gnbs(best_idx).connected_ues(end+1)   = ues(u).id;
                gnbs(best_idx).ue_slice_map(int32(ues(u).id)) = int32(si);
                
                gnbs(src_idx).slice_cur_ues(si) = gnbs(src_idx).slice_cur_ues(si) - 1;
                gnbs(src_idx).connected_ues = gnbs(src_idx).connected_ues( ...
                    gnbs(src_idx).connected_ues ~= ues(u).id);
                gnbs(src_idx).rb_ue(gnbs(src_idx).rb_ue == ues(u).id) = -1;
                if isKey(gnbs(src_idx).ue_slice_map, int32(ues(u).id))
                    remove(gnbs(src_idx).ue_slice_map, int32(ues(u).id));
                end
                
                ues(u).serving_gnb = gnbs(best_idx).id;
                n_ho = n_ho + 1;
            end
        end
    end
end

% ================================================================
%  CAN BANG TAI
% ================================================================
function [gnbs, ues, n_lb] = loadBalance(gnbs, ues)
    % Nguong load threshold chay ngau nhien tu 75% den 90%
    LOAD_THRESHOLD = 0.75 + rand() * 0.15; 
    n_lb = 0;
    
    for g = 1:numel(gnbs)
        n_alloc = sum(gnbs(g).rb_ue >= 0);
        load_g  = n_alloc / gnbs(g).n_rb;
        if load_g < LOAD_THRESHOLD
            continue;
        end
        
        target_idx = -1;
        min_load   = 1.0;
        for g2 = 1:numel(gnbs)
            if g2 == g
                continue;
            end
            if ~strcmp(gnbs(g2).band, gnbs(g).band)
                continue;
            end
            n2 = sum(gnbs(g2).rb_ue >= 0);
            l2 = n2 / gnbs(g2).n_rb;
            if l2 < min_load
                min_load   = l2;
                target_idx = g2;
            end
        end
        
        if target_idx <= 0 || min_load > 0.7
            continue;
        end
        
        for u = 1:numel(ues)
            if ues(u).serving_gnb == gnbs(g).id && ...
               ues(u).state == 1 && ues(u).slice == 1
                si = 1;
                if gnbs(target_idx).slice_cur_ues(si) < gnbs(target_idx).slice_max_ues(si)
                    gnbs(target_idx).slice_cur_ues(si)    = gnbs(target_idx).slice_cur_ues(si) + 1;
                    gnbs(target_idx).connected_ues(end+1) = ues(u).id;
                    
                    gnbs(g).slice_cur_ues(si) = gnbs(g).slice_cur_ues(si) - 1;
                    gnbs(g).connected_ues = gnbs(g).connected_ues( ...
                        gnbs(g).connected_ues ~= ues(u).id);
                    gnbs(g).rb_ue(gnbs(g).rb_ue == ues(u).id) = -1;
                    
                    ues(u).serving_gnb = gnbs(target_idx).id;
                    n_lb = n_lb + 1;
                    break;
                end
            end
        end
    end
end

% ================================================================
%  CAC HAM PHU TRO
% ================================================================
function idx = findGNBidx(gnbs, gnb_id)
    idx = -1;
    for g = 1:numel(gnbs)
        if gnbs(g).id == gnb_id
            idx = g;
            return;
        end
    end
end

function r = slicePacketRate(slice)
    switch slice
        case 1,   base_r = 0.1;
        case 2,   base_r = 0.01;
        otherwise, base_r = 0.001;
    end
    % Dao dong toc do sinh goi +- 20%
    r = base_r * (0.8 + rand() * 0.4); 
end

function d = sliceCoreDelay(slice)
    switch slice
        case 1,   base_d = 5.0;
        case 2,   base_d = 0.5;
        otherwise, base_d = 50.0;
    end
    % Dao dong thoi gian tre cot loi +- 10%
    d = base_d * (0.9 + rand() * 0.2); 
end

function d = computeRadioDelay(sinr_dB)
    if sinr_dB > 20.0
        retx = 1.0;
    elseif sinr_dB > 10.0
        retx = 1.5 + rand()*0.5; % Dao dong retry tx
    elseif sinr_dB > 0.0
        retx = 2.5 + rand()*1.0;
    else
        retx = 4.0 + rand()*2.0;
    end
    d = 0.5 * retx;
end

function lat = maxLatency(slice)
    switch slice
        case 1,   lat = 300.0;
        case 2,   lat = 1.0;
        otherwise, lat = 10000.0;
    end
end

% ================================================================
%  IN BAO CAO TIEN DO
% ================================================================
function printProgressReport(t, dur, gnbs, ues, tput_hist, n_ho, n_qos)
    fprintf('\n--- T=%.1f ms  (%.0f%%) ---\n', t, t/dur*100);
    fprintf('gNodeBs:\n');
    for g = 1:numel(gnbs)
        n_alloc  = sum(gnbs(g).rb_ue >= 0);
        load_val = n_alloc / gnbs(g).n_rb;
        if strcmp(gnbs(g).band, 'FR1')
            band_str = 'FR1 Sub-6 ';
        else
            band_str = 'FR2 mmWave';
        end
        fprintf('  gNB %2d [%s] %.1f GHz  %.0f MHz  %d*%d MIMO  Load:%.0f%%  UEs:%d\n', ...
            gnbs(g).id, band_str, gnbs(g).freq_GHz, gnbs(g).bw_MHz, ...
            gnbs(g).tx_ant, gnbs(g).rx_ant, load_val*100, numel(gnbs(g).connected_ues));
    end
    fprintf('UE mau (8 dau):\n');
    state_names = {'IDLE','CONNECTED','HANDOVER'};
    shown = 0;
    for u = 1:numel(ues)
        s = min(ues(u).state + 1, 3);
        fprintf('  UE %3d [%s] State:%-11s gNB:%3d  SINR:%6.1f dB  RSRP:%7.1f dBm  CQI:%2d  Tput:%7.2f Mbps\n', ...
            ues(u).id, ues(u).category, state_names{s}, ues(u).serving_gnb, ...
            ues(u).sinr_dB, ues(u).rsrp_dBm, ues(u).cqi, ues(u).throughput);
        shown = shown + 1;
        if shown >= 8
            fprintf('  ... (%d UE khac)\n', numel(ues) - 8);
            break;
        end
    end
    n       = min(numel(tput_hist), 100);
    avg_t   = mean(tput_hist(max(1,end-n+1):end));
    fprintf('Tong throughput TB: %.2f Mbps | Handover: %d | Vi pham QoS: %d\n', avg_t, n_ho, n_qos);
end

% ================================================================
%  IN BAO CAO CUOI
% ================================================================
function printFinalReport(gnbs, ues, tput_hist, total_delivered, total_delay_ms, ...
                          total_handovers, qos_violations, sim_time_ms, wall_sec)
    fprintf('\n======================================================\n');
    fprintf('              KET QUA MO PHONG 5G NR                 \n');
    fprintf('======================================================\n');
    avg_tput  = mean(tput_hist);
    peak_tput = max(tput_hist);
    avg_delay = 0;
    if total_delivered > 0
        avg_delay = total_delay_ms / total_delivered;
    end
    fprintf('HIEU NANG MANG:\n');
    fprintf('  Throughput trung binh : %8.2f Mbps\n', avg_tput);
    fprintf('  Throughput dinh       : %8.2f Mbps\n', peak_tput);
    fprintf('  Tong goi tin          : %8d\n',         total_delivered);
    fprintf('  Tre E2E trung binh    : %8.2f ms\n',    avg_delay);
    qos_pct = 0;
    if total_delivered > 0
        qos_pct = 100.0 * qos_violations / total_delivered;
    end
    fprintf('  Vi pham QoS           : %8d (%.2f%%)\n', qos_violations, qos_pct);
    fprintf('  Tong handover         : %8d\n',            total_handovers);
    fprintf('  Tan suat handover     : %8.2f /s\n',       total_handovers/(sim_time_ms/1000));
    fprintf('\nTHONG KE THEO SLICE:\n');
    slice_names = {'eMBB','URLLC','mMTC'};
    for si = 1:3
        tput_sum = 0; ue_cnt = 0;
        for u = 1:numel(ues)
            if ues(u).slice == si
                tput_sum = tput_sum + ues(u).throughput;
                ue_cnt   = ue_cnt + 1;
            end
        end
        fprintf('  %-6s : %3d UEs  Throughput: %7.2f Mbps\n', slice_names{si}, ue_cnt, tput_sum);
    end
    fprintf('\nTOM TAT gNB:\n');
    for g = 1:numel(gnbs)
        n_alloc  = sum(gnbs(g).rb_ue >= 0);
        load_val = n_alloc / gnbs(g).n_rb;
        fprintf('  gNB %2d : Tai=%.1f%%  UE ket noi: %d\n', ...
            gnbs(g).id, load_val*100, numel(gnbs(g).connected_ues));
    end
    fprintf('\nThoi gian mo phong : %.2f s thuc / %.0f ms sim\n', wall_sec, sim_time_ms);
    fprintf('Ho so tang toc     : %.0fx\n', (sim_time_ms/1000)/wall_sec);
    fprintf('======================================================\n\n');
end

% ================================================================
%  VE DO THI KET QUA
% ================================================================
function plotResults(tput_hist, step_ms, gnbs, ues)
    t_axis = (1:numel(tput_hist)) * step_ms;
    figure('Name','5G NR Simulation Results','NumberTitle','off','Position',[100 100 1200 800]);
    subplot(2,3,1);
    plot(t_axis, tput_hist, 'b-', 'LineWidth', 1.2);
    xlabel('Thoi gian (ms)'); ylabel('Throughput (Mbps)');
    title('Throughput He Thong'); grid on;
    subplot(2,3,2);
    sinr_vals = arrayfun(@(u) u.sinr_dB, ues);
    histogram(sinr_vals, 20, 'FaceColor', [0.2 0.6 0.8]);
    xlabel('SINR (dB)'); ylabel('So UE');
    title('Phan Phoi SINR'); grid on;
    subplot(2,3,3);
    loads   = arrayfun(@(g) sum(g.rb_ue >= 0)/g.n_rb*100, gnbs);
    gnb_ids = arrayfun(@(g) g.id, gnbs);
    bar(gnb_ids, loads, 'FaceColor', [0.8 0.4 0.2]);
    xlabel('gNB ID'); ylabel('Tai (%)');
    title('Tai Tai Cac gNB'); grid on; ylim([0 100]);
    subplot(2,3,4);
    slice_names = {'eMBB','URLLC','mMTC'};
    slice_tput  = zeros(1,3);
    for si = 1:3
        for u = 1:numel(ues)
            if ues(u).slice == si
                slice_tput(si) = slice_tput(si) + ues(u).throughput;
            end
        end
    end
    bar(1:3, slice_tput, 'FaceColor', [0.3 0.7 0.4]);
    set(gca, 'XTickLabel', slice_names);
    ylabel('Throughput (Mbps)'); title('Throughput Theo Slice'); grid on;
    subplot(2,3,5);
    rsrp_vals = arrayfun(@(u) u.rsrp_dBm, ues);
    n_show    = min(50, numel(rsrp_vals));
    bar(1:n_show, rsrp_vals(1:n_show), 'FaceColor', [0.6 0.3 0.7]);
    xlabel('UE Index'); ylabel('RSRP (dBm)');
    title(sprintf('RSRP (50 UE dau / %d tong)', numel(ues))); grid on;
    subplot(2,3,6);
    hold on;
    colors = {[1 0.2 0.2], [0.2 0.7 0.2], [0.2 0.2 1]};
    s_labels = {'eMBB','URLLC','mMTC'};
    plotted = false(1,3);
    for u = 1:numel(ues)
        si = ues(u).slice;
        if ~plotted(si)
            plot(ues(u).pos(1), ues(u).pos(2), 'o', ...
                'Color', colors{si}, 'MarkerFaceColor', colors{si}, ...
                'DisplayName', s_labels{si}, 'MarkerSize', 4);
            plotted(si) = true;
        else
            plot(ues(u).pos(1), ues(u).pos(2), 'o', ...
                'Color', colors{si}, 'MarkerFaceColor', colors{si}, ...
                'HandleVisibility', 'off', 'MarkerSize', 4);
        end
    end
    for g = 1:numel(gnbs)
        if strcmp(gnbs(g).band, 'FR1')
            plot(gnbs(g).pos(1), gnbs(g).pos(2), '^k', 'MarkerSize', 12, ...
                'MarkerFaceColor', 'k', 'DisplayName', sprintf('gNB%d FR1', gnbs(g).id));
        else
            plot(gnbs(g).pos(1), gnbs(g).pos(2), 'sk', 'MarkerSize', 12, ...
                'MarkerFaceColor', 'y', 'DisplayName', sprintf('gNB%d FR2', gnbs(g).id));
        end
    end
    legend('Location','best','FontSize',7);
    xlabel('X (m)'); ylabel('Y (m)');
    title('Vi Tri UE va gNB'); grid on; axis equal;
    hold off;
    sgtitle('Ket Qua Mo Phong 5G NR (3GPP Rel-17)', 'FontSize', 13, 'FontWeight', 'bold');
end
