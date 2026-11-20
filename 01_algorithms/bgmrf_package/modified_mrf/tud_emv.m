function [vnew,info]=tud_emv(rho,mu,u,v,C)
% Copy V603's EM block verbatim after binding its original variable names.
q_hat=mu; k_on=1; var_on=u; v_act=v;
lam=C.em_damping; v_min=C.v_box(1); v_max=C.v_box(2);
rho_floor=C.em_mass_floor; learn=true;
    if learn
        sw = sum(rho);
        if sw < rho_floor
            % 分母退化：跳过，不外推
        else
            v_emp = sum(rho .* (abs(k_on.*q_hat).^2 + var_on)) / sw;
            v_act = (1-lam)*v_act + lam*v_emp;
            v_act = min(max(v_act, v_min), v_max);
        end
    end
vnew=v_act; energy=sum(rho.*(abs(mu).^2+u));
info=struct('mass',sw,'skipped',sw<rho_floor,'Qold',NaN,'Qnew',NaN);
if sw>=rho_floor
    info.Qold=-sw*log(v)-energy/v;
    info.Qnew=-sw*log(vnew)-energy/vnew;
    assert(info.Qnew>=info.Qold-1e-10*(1+abs(info.Qold)),'TPE:EM_Q','Fixed-statistic slab objective decreased');
end
end
