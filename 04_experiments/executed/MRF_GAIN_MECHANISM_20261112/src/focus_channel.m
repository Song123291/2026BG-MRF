function [D,captured] = focus_channel(s,seed,root)
% Controlled representations; ETU specular approximation is explicitly named.
captured=1;
if startsWith(s,'PROJECT')
    mig=char([39033 30446 36801 31227]);
    f=fullfile(root,mig,'experiments','BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_CONFIRM_20261101', ...
        'truth',sprintf('TEST_c%03d.mat',seed));
    T=load(f,'H'); assert(isequal(size(T.H),[64,128]));
    D=T.H(mod(-10:10,64)+1,1:40);
    captured=sum(abs(D(:)).^2)/sum(abs(T.H(:)).^2);
elseif startsWith(s,'SYNTH')
    rng(seed,'twister'); D=zeros(40,50); mask=false(size(D));
    for b=1:5
        for k=1:1000
            r=randi(37); c=randi(47);
            if ~any(mask(r:r+3,c:c+3),'all'), break; end
        end
        mask(r:r+3,c:c+3)=true;
    end
    assert(nnz(mask)==80);
    D(mask)=(randn(80,1)+1i*randn(80,1))/sqrt(2);
else
    rng(seed,'twister'); N=42; M=128;
    delays=[0 50 120 200 230 500 1600 2300 5000]*1e-9;
    powers=10.^([-1 -1 -1 0 0 0 -3 -5 -7]/10); powers=powers/sum(powers);
    if strcmp(s,'ETU9_CLASSICAL_TF')
        % Classical Doppler Rayleigh taps: E[g(t)g(t')*]=J0(2*pi*fD*(t-t')).
        % Exact finite Gaussian covariance sampling, independent across taps.
        C=besselj(0,2*pi*300*.001*((0:N-1)'-(0:N-1)));
        [U,L]=eig((C+C')/2); L=max(real(diag(L)),0);
        gains=(U*diag(sqrt(L)))*((randn(N,9)+1i*randn(N,9))/sqrt(2));
        gains=gains.*sqrt(powers);
        H=gains*exp(-1i*2*pi*(delays(:)*((0:M-1)*15000)));
        D=ifft(fft(H,[],1),[],2)*sqrt(M/N);
        D=fftshift(D,1);
        D=D/sqrt(sum(abs(D(:)).^2));
        return;
    end
    nu=300*cos(pi*rand(1,9));
    g=sqrt(powers/2).*(randn(1,9)+1i*randn(1,9));
    D=zeros(N,M);
    for p=1:9
        kl=nu(p)*N*.001; ll=delays(p)*M*15000;
        if strcmp(s,'ETU9_SPECULAR_GRID')
            kr=mod(round(kl),N)+1; lr=mod(round(ll),M)+1;
            D(kr,lr)=D(kr,lr)+g(p);
        else
            % Full periodic kernel, INCLUDING its complex phase. No window.
            wk=dirkernel(N,(0:N-1)'-kl);
            wl=dirkernel(M,(0:M-1)'-ll);
            D=D+g(p)*wk*wl.';
        end
    end
    D=fftshift(D,1); % contiguous signed Doppler coordinates for open lattice
end
if contains(s,'SHUFFLED')
    rng(seed+700000,'twister'); D=reshape(D(randperm(numel(D))),size(D));
end
D=D/sqrt(sum(abs(D(:)).^2));
end

function w=dirkernel(L,x)
w=exp(-1i*2*pi/L*(x*(0:L-1)))*ones(L,1)/L;
end
