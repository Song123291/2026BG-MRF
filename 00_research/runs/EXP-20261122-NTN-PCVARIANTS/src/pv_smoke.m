function R = pv_smoke(C)
%PV_SMOKE -- ONE SLOT, THE FOUR PC BUILDS, NOTHING ELSE.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% THE SMOKE CHECKS THAT THE FOUR BUILDS RUN, THAT NONE OF THEM FAILS,
% AND THAT THE b = 0.01 AND paper_rel BUILDS REPRODUCE THE UPSTREAM ROWS
% ON THIS SLOT (THE SAME COMPARISON THE DEV GATE MAKES, ON ONE SLOT).
R = struct();
R.n_fail = 0; R.n_rows = 0;
cid = 'MAIN01'; snr = 0;
S = nt6_scene_ntn(C,cid,snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
key = sprintf('%s_S%02d',cid,snr);
[phdr, prows] = nt6_read_csv(fullfile(C.curve_case,[key '.csv']));
[qhdr, qrows] = nt6_read_csv(fullfile(C.pcrel_case,[key '.csv']));
p_id = find(strcmp(phdr,'the_algorithm_id'),1);
p_sha = find(strcmp(phdr,'the_input_sha256'),1);
q_id = find(strcmp(qhdr,'the_algorithm_id'),1);
q_sha = find(strcmp(qhdr,'the_input_sha256'),1);
fprintf('  SMOKE %s @ %g dB\n',cid,snr);
for ia = 1:numel(C.arm_instrumented)
    id = C.arm_instrumented{ia};
    t0 = tic; A = pv_arms(C,S.G,obs,id); w = toc(t0);
    hsha = nt6_sha_num(A.h_hat);
    nmse = nt6_score(S.G,A.h_hat,S.H_path_grid);
    nmse_db = 10*log10(max(nmse,realmin));
    fprintf('    %-22s NMSE %+8.4f dB   iters %2d   %.2f s   sha %s\n', ...
        A.arm_name, nmse_db, A.iters, w, hsha(1:12));
    % ---- the UPSTREAM COMPARISON (WHERE THERE IS ONE) --------------------
    up = '';
    if any(strcmp(id,C.arm_reused_curve))
        k = find(strcmp(prows(:,p_id),id),1);
        up = prows{k,find(strcmp(phdr,'the_h_hat_sha256'),1)};
    elseif any(strcmp(id,C.arm_reused_pcrel))
        k = find(strcmp(qrows(:,q_id),id),1);
        up = qrows{k,find(strcmp(qhdr,'the_h_hat_sha256'),1)};
    end
    if ~isempty(up)
        if strcmp(up,hsha)
            fprintf('      the upstream row reproduces BIT FOR BIT\n');
        else
            fprintf('      THE UPSTREAM ROW DOES NOT REPRODUCE (upstream %s)\n',up(1:12));
            R.n_fail = R.n_fail + 1;
        end
    end
    % ---- the INPUT HASH --------------------------------------------------
    if any(strcmp(id,C.arm_reused_curve))
        k = find(strcmp(prows(:,p_id),id),1);
        if ~strcmp(prows{k,p_sha},input_sha), R.n_fail = R.n_fail + 1; end
    elseif any(strcmp(id,C.arm_reused_pcrel))
        k = find(strcmp(qrows(:,q_id),id),1);
        if ~strcmp(qrows{k,q_sha},input_sha), R.n_fail = R.n_fail + 1; end
    end
    R.n_rows = R.n_rows + 1;
    if strcmp(A.status,'failed') || ~A.numerical_valid
        fprintf('      the build FAILED or is numerically invalid\n');
        R.n_fail = R.n_fail + 1;
    end
end
fprintf('  SMOKE: %d builds, %d problems\n',R.n_rows,R.n_fail);
end
