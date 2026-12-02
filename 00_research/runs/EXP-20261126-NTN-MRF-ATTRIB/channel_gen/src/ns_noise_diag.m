% identity_group: STAT

function rows = ns_noise_diag(round_dir, C, case_id, rx_cfo, Y_clean, seed_base, n_real)
%NS_NOISE_DIAG  The noise diagnostic on the first registered main case.
%   rows = ns_noise_diag(round_dir, C, case_id, rx_cfo, Y_clean, seed_base, n_real)
%
%   WHAT THE NOISE IS ADDED TO (the reference domain)
%     The noise is added at the RECEIVER INPUT, i.e. to the received
%     waveform after the channel and after the transmitter's common
%     frequency offset, and before the receiver's compensation.  The
%     reference domain is the WHOLE received frame, the cyclic prefix
%     included: that is what the receiver actually samples.  The end
%     transient of the fractional-delay filter (24 samples) and the
%     samples the CP carries are therefore part of the signal power and
%     are NOT excluded.
%
%   HOW THE NOISE POWER IS SET
%     From the REGISTERED average received pilot power, i.e. the frame
%     average of |y|^2 at the receiver input.  The target SNR refers to
%     that registered power; it is NOT forced to be equal realisation by
%     realisation.  The ACTUAL SNR of every realisation is recorded.
%
%   THE COMPLEX NOISE VARIANCE
%     Circularly symmetric complex Gaussian noise.  The TOTAL variance
%     sigma^2 is split equally between the real and the imaginary parts:
%         E[Re(n)^2] = E[Im(n)^2] = sigma^2 / 2.
%     The measured ratio is recorded so the convention can be checked.
%
%   WHAT IS MEASURED
%     The delay-Doppler grid of the noisy reception (after the ideal
%     compensation) is compared with the noise-free one: the per-cell
%     signal and noise powers give a per-cell SNR on the occupied cells
%     and on the empty ones.

ident = ns_identity(round_dir);
L = numel(rx_cfo);
sig_pow = mean(abs(rx_cfo).^2);          % the registered average received power
snr_list = C.cases.noise_snr_db(:).';

rows = {};
for is = 1:numel(snr_list)
    snr_db = snr_list(is);
    sigma2 = sig_pow / 10^(snr_db/10);    % the total complex noise variance
    for j = 1:n_real
        seed = seed_base + (j-1);
        rs = RandStream('mt19937ar','Seed', seed);
        re = sqrt(sigma2/2)*randn(rs, L, 1);
        im = sqrt(sigma2/2)*randn(rs, L, 1);
        nz = re + 1j*im;

        noise_pow = mean(abs(nz).^2);
        snr_act = 10*log10(sig_pow/max(noise_pow, realmin));
        vre = var(re); vim = var(im);

        % the receiver: the ideal compensation, then the delay-Doppler grid
        rx_n = ns_apply_cfo(rx_cfo + nz, C.common.f_sat_hz, -1, C);
        Yn = ns_otfs_demod(rx_n, C);
        dY = Yn - Y_clean;
        sig_c = abs(Y_clean(:)).^2;
        noi_c = abs(dY(:)).^2;
        occ = sig_c > 0.01*max(sig_c);
        if any(occ)
            snr_occ = 10*log10(median(sig_c(occ)./max(noi_c(occ), realmin)));
        else
            snr_occ = NaN;
        end
        snr_empty = 10*log10(median(sig_c(~occ)./max(noi_c(~occ), realmin)));
        rel = norm(dY(:))/max(norm(Y_clean(:)), eps);

        rows(end+1,:) = {case_id, snr_db, j, seed, sig_pow, sigma2, noise_pow, ...
            snr_act, vre, vim, vre/max(vim, realmin), snr_occ, snr_empty, rel, ...
            ident.identity}; %#ok<AGROW>
    end
end
end
