function pol = r2_replay_guard()
% R2_REPLAY_GUARD — CODE_RUNTIME_R2 historical-replay authorization policy.
%
% Scope: ONLY inside current_program_r2 (new r2 package). No historical shared
% file is modified by this guard. It expresses the RUNTIME_CONTRACT.md sec3
% whitelist/blacklist for already-consumed resources used as HISTORICAL REPLAY.
%
% Identity: HISTORICAL_REPLAY_CONSUMED — these values are NOT new data and NOT
% unconsumed. Any value outside the whitelist is unauthorized for this round.
%
% Whitelist (allowed replay):
pol.identity         = 'HISTORICAL_REPLAY_CONSUMED';
pol.authorized_by    = 'RUNTIME_CONTRACT.md sec3 (CODE_RUNTIME_R2, frozen 2026-10-08)';
pol.chan_segment     = [993001 993300];   % protocol chan_seeds first..last
pol.noise_base       = 4290000000;        % protocol noise_base
pol.noise_last_seed  = 4290014693;        % flag: streams ..4290014693
pol.nS               = 7;                 % snrs 0:5:30; formula step 49=7*7
pol.bootstrap_seed   = 982001;            % protocol bootstrap.seed
pol.bootstrap_B      = 5000;              % protocol bootstrap.B
pol.output_root_rel  = fullfile('results', 'CURRENT_PROGRAM_R2');
% Blacklist (explicitly forbidden this round; zero calls):
pol.forbidden_segment    = [1022001 1022300];   % CONFIRM segment
pol.forbidden_noise_base = 4280000000;          % CONFIRM noise base
pol.forbidden_note = ['CONFIRM segment 1022001:1022300 and noise_base 4280000000 ' ...
    'are forbidden; any new evaluation segment is unauthorized this round'];
end
