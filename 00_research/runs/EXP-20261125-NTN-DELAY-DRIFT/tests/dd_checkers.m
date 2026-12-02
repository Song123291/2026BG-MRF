% identity_group: XCHK

function [val, tol, verdict, desc] = dd_checkers(kind, C, y_dyn, y_static, f0, tau_dot)
%DD_CHECKERS  The three acceptance checkers of the round.
%   [val, tol, verdict, desc] = dd_checkers(kind, C, y_dyn, y_static, f0, tau_dot)
%
%   kind:
%     'DRIFT_PRESENT'     the ENVELOPE must drift: the difference between
%                         the dynamic and the static output frequency must
%                         be exactly -f0*tau_dot (the envelope's own
%                         contribution to the tone frequency).
%                         FAULT: 'no envelope drift' makes it 0, i.e.
%                         a relative error of 1 against a tolerance of
%                         1e-4 -- four decades of discrimination.
%     'DRIFT_SIGN'        the SIGN of the measured delay change must
%                         agree with the configured sign of tau_dot.
%                         FAULT: 'sign flipped' makes it -1.
%     'NO_DOUBLE_DOPPLER' the carrier phase must be derived from the SAME
%                         delay trajectory: the measured output frequency
%                         must equal f0 - (f0+fc)*tau_dot, with no second,
%                         same-origin Doppler added.
%                         FAULT: 'double Doppler' adds nu_tot again.
%
%   The tolerances are NUMERICAL properties of the chosen interpolation (the
%   non-ideality of the Kaiser-sinc kernel's phase response), NOT
%   performance targets; they are registered in the config.
%
%   The checkers are used by BOTH the fault fixtures (tests/dd_test_faults.m)
%   and the real run (tools/dd_run_cases.m), so that a checker that cannot
%   fail is caught by the fault stage itself.

fc = C.geom.fc_hz;
switch upper(kind)
    case 'DRIFT_PRESENT'
        f1 = dd_tone_freq(y_dyn, C);
        f2 = dd_tone_freq(y_static, C);
        expected = -f0 * tau_dot;
        val = abs((f1 - f2) - expected) / max(abs(expected), 1e-12);
        tol = C.tol.drift_presence_rel;
        verdict = (val <= tol);
        desc = 'the envelope drift contributes exactly -f0*tau_dot to the output frequency';

    case 'DRIFT_SIGN'
        f1 = dd_tone_freq(y_dyn, C);
        f2 = dd_tone_freq(y_static, C);
        d = f1 - f2;
        val = sign(d) * sign(-f0 * tau_dot);
        tol = 0;
        verdict = (val > 0);
        desc = 'the sign of the measured delay change agrees with the configured sign of tau_dot';

    case 'NO_DOUBLE_DOPPLER'
        f1 = dd_tone_freq(y_dyn, C);
        expected = f0 - (f0 + fc) * tau_dot;
        val = abs(f1 - expected) / abs(expected);
        tol = C.tol.analytic_drift_frequency_rel;
        verdict = (val <= tol);
        desc = 'the carrier phase comes from the same delay trajectory (no second Doppler)';

    otherwise
        error('DD:CHK:KIND', 'Unknown checker "%s".', kind);
end
if verdict
    verdict = 'PASS';
else
    verdict = 'FAIL';
end
end
