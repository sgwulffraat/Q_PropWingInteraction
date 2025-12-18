%%% Elementary effects method
% func: callback function returning objective values
function elemEffects(obj,func)

% default options; can be overridden by Options.ElemEffects
defaults.Grid         = 4;
defaults.Trajectories = 4;
defaults.Retries      = 3;

% process options
opt = mergeStructs(obj.Options.ElemEffects,defaults);

if opt.Grid < 1 || mod(opt.Grid,1) ~= 0
    error('Optimiser:elemEffects','options.Grid should be an integer with a value equal to or larger than 1');
end

if opt.Trajectories < 2 || mod(opt.Trajectories,1) ~= 0
    error('Optimiser:elemEffects','options.Trajectories should be an integer with a value equal to or larger than 2');
end    

if opt.Retries < 0 || mod(opt.Retries,1) ~= 0
    error('Optimiser:elemEffects','options.Retries should be an integer with a value equal to or larger than 0');
end 

% initialize data
delta   = opt.Grid/(2*(opt.Grid-1));    % change in variable
step    = 1/(opt.Grid-1);               % distance between grid points
pgrid   = 0:step:1-delta;               % grid points
t       = 1;                             
k       = length(find(obj.Problem.Selected>0));    % no. of variables
t_run   = zeros(opt.Trajectories,k+1);
retries = 0;

% For algorithm implementation details see:
% 'Sensitivity analysis in practice' by A. Saltelli et al.
while t <= opt.Trajectories
    xs = pgrid(randi([1 length(pgrid)], 1, k));
    
    Ds = eye(k,k) .* sign(randn(k,k));

    Ps = eye(k,k);
    Ps = Ps(:,randperm(size(Ps,2)));
    
    B = tril(ones(k+1,k),-1);
    J = ones(k+1,k);

    Bs = (ones(k+1,1)*xs + (delta/2)*((2*B - J)*Ds + J))*Ps;
    
    try
        for i=1:(k+1)  
            obj.showMessage(sprintf('Trajectory: %u/%u | Iter: %u/%u | Retries: %u/%u',...
                t,opt.Trajectories,i,k+1,retries,opt.Retries));

            tid = tic;
            y(t,i,:) = func(Bs(i,:));
            t_run(t,i) = toc(tid);

            if sum(isnan(y(t,i,:))) > 0
            	error('Optimiser:elemEffects','Objective function returned NaN');               
            end
            
            if i>1
                d(t,i-1,:) = (y(t,i,:) - y(t,i-1,:)) / delta * Ds(i-1,i-1);
            end            

            runs  = (opt.Trajectories - t + 1)*(k+1) - i;
            t_est = runs*mean(t_run(t_run>0));
            if t_est > 60
                t_str = sprintf('%.1f min',t_est/60);
            else
                t_str = sprintf('%.1f sec',t_est);
            end
            obj.showMessage(sprintf('Estimated time %s',t_str));
        end
    catch err
        obj.showMessage(sprintf('Error: %s.',err.message));
        obj.showMessage('Trying new trajectory.');
        retries = retries + 1;
        
        if retries >= opt.Retries
            obj.showMessage(sprintf('Sensitivity analysis stopped after encountering %u errors',retries));
            rethrow(err);
        else
            continue;
        end
    end
    
    for i=1:size(d,3)
        d(t,:,i) = d(t,:,i) * Ps;
    end
    
    t = t+1;
end

% compute average mu, mu* and sigma
r = opt.Trajectories;
for i=1:size(d,3)
    mu(i,:)      = 1/r * sum(d(:,:,i),1); % mean
    mus(i,:)     = 1/r * sum(abs(d(:,:,i)),1); % alternate (improved) mean using absolute values
    sigma(i,:)   = sqrt(1/(r-1) * sum((d(:,:,i) - repmat(mu(i,:),r,1)).^2,1)); % corrected standard deviation
    sigma_n(i,:) = sqrt(1/r     * sum((d(:,:,i) - repmat(mu(i,:),r,1)).^2,1)); % uncorrected standard deviation
end

% note that results are rather qualitative than quantitative
obj.Results.Sensitivity.Method    = 'ElemEffects';
obj.Results.Sensitivity.Mu        = mu;
obj.Results.Sensitivity.Mu_s      = mus;
obj.Results.Sensitivity.Sigma     = sigma;
obj.Results.Sensitivity.Sigma_n   = sigma_n;
obj.Results.Sensitivity.Euclidean = sqrt(sigma.^2 + mus.^2);
obj.Results.Sensitivity.Labels    = obj.Data.Problem.Labels;

[~,ranks] = sort(obj.Results.Sensitivity.Euclidean,2,'descend');

obj.Results.Sensitivity.Ranks = ranks;

if obj.Options.General.ShowPlots
    showSensPlots(obj);
end
    
end