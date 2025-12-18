function [DATA] = create_controldata(choice, controlset, controlvar, MODELDATA)

switch choice
    case 'ZXNH'
        DATA.speed_lpc = controlset(1);
        DATA.speed_ipc = controlset(2);
        DATA.speed_hpc = controlvar;
        DATA.beta_lpc = controlset(3);
        DATA.beta_ipc = controlset(4);
        DATA.beta_hpc = controlset(5);
        DATA.beta_hpt = controlset(6);
        DATA.beta_ipt = controlset(7);
        DATA.beta_lpt = controlset(8);
        DATA.T04 = controlset(9)*MODELDATA.T04;
        DATA.bypass_ratio = controlset(10)*MODELDATA.bypass_ratio;
    case 'ZT4'
        DATA.speed_lpc = controlset(1);
        DATA.speed_ipc = controlset(2);
        DATA.speed_hpc = controlset(3);
        DATA.beta_lpc = controlset(4);
        DATA.beta_ipc = controlset(5);
        DATA.beta_hpc = controlset(6);
        DATA.beta_hpt = controlset(7);
        DATA.beta_ipt = controlset(8);
        DATA.beta_lpt = controlset(9);
        DATA.T04 = controlvar;
        DATA.bypass_ratio = controlset(10)*MODELDATA.bypass_ratio;
    case 'limiter'
        DATA.speed_lpc = controlset(1);
        DATA.speed_ipc = controlset(2);
        DATA.speed_hpc = controlset(3);
        DATA.beta_lpc = controlset(4);
        DATA.beta_ipc = controlset(5);
        DATA.beta_hpc = controlset(6);
        DATA.beta_hpt = controlset(7);
        DATA.beta_ipt = controlset(8);
        DATA.beta_lpt = controlset(9);
        DATA.T04 = controlset(10)*MODELDATA.T04;
        DATA.bypass_ratio = controlset(11)*MODELDATA.bypass_ratio;
end
end
