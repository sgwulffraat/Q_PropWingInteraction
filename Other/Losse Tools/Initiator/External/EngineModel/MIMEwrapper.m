function[F, mdotf, MIME_model] = MIMEwrapper(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR, MIME_model)
    %% MIMEWRAPPER Wrapper function for allowing the use of MIME with current
    %Initiator inputs.

    always_rebuild = false;
    
    %% Set up MIME options structures
    options.name              = 'MIME engine model';
    options.Mach              = Mach;
    options.altitude          = Alt;
    options.inlet.name        = 'Inlet';
    options.inlet.diameter    = D;
    options.inlet.flow        = 1;
    options.inlet.stat_out    = 2;
    options.fan.name          = 'Fan';
    options.fan.flow          = 1;
    options.fan.flow_bp       = 2;
    options.fan.shaft         = 2;
    options.fan.stat_in       = 2;
    options.fan.stat_out      = 21;
    options.fan.stat_out_bp   = 13;
    options.fan.PRC           = FPRC;
    options.fan.PRD           = FPRD;
    options.fan.BPR           = BPR;
    options.compressor(1).name    = 'LPC';
    options.compressor(1).flow    = 1;
    options.compressor(1).shaft   = 2;
    options.compressor(1).stat_in = 21;
    options.compressor(1).stat_out= 25;
    options.compressor(1).PR      = LPCPR;
    options.compressor(2).name    = 'HPC';
    options.compressor(2).flow    = 1;
    options.compressor(2).shaft   = 1;
    options.compressor(2).stat_in = 25;
    options.compressor(2).stat_out= 3;
    options.compressor(2).PR      = HPCPR;
    options.compressor(2).alpha_out = 0;
    options.combustor.name        = 'Combustor';
    options.combustor.flow        = 1;
    options.combustor.stat_in     = 3;
    options.combustor.stat_out    = 4;
    options.combustor.tt_out      = tt4;
    options.combustor.PR          = CCPR;
    options.turbine(1).name       = 'HPT';
    options.turbine(1).flow       = 1;
    options.turbine(1).shaft      = 1;
    options.turbine(1).stat_in    = 4;
    options.turbine(1).stat_out   = 45;
    options.turbine(2).name       = 'LPT';
    options.turbine(2).flow       = 1;
    options.turbine(2).shaft      = 2;
    options.turbine(2).stat_in    = 45;
    options.turbine(2).stat_out   = 5;
    options.turbine(2).alpha_out  = 0;
    options.nozzle(1).name    = 'Hot nozzle';
    options.nozzle(1).flow    = 1;
    options.nozzle(1).stat_in = 5;
    options.nozzle(1).stat_out= 8;
    options.nozzle(2).name    = 'Cold nozzle';
    options.nozzle(2).flow    = 2;
    options.nozzle(2).stat_in = 13;
    options.nozzle(2).stat_out= 18;
    options.flow(1).name      = 'Core flow';
    options.flow(1).flow      = 1;
    options.flow(1).Mach      = Mach;
    options.flow(1).altitude  = Alt;
    options.flow(1).hasAmbient= true;
    options.flow(2).name      = 'Bypass flow';
    options.flow(2).flow      = 2;
    options.flow(3).name      = 'Bleed flow';
    options.flow(3).flow      = 99;
    options.shaft(1).name      = 'High-speed shaft';
    options.shaft(1).shaft    = 1;
    options.shaft(1).innermost= false;
    options.shaft(2).name      = 'Low-speed shaft';
    options.shaft(2).shaft    = 2;
    options.shaft(2).innermost= true;

    %% Create or update engine model object
    if isempty(MIME_model) || always_rebuild == true
        MIME_model = AeroEngine(options.name, options);
    else
        for i=1:length(MIME_model.components)
            if isa(MIME_model.components{1,i}, 'Inlet')
                if MIME_model.components{1,i}.diameter ~= options.inlet.diameter
                    disp(['Inlet diameter change to ' num2str(options.inlet.diameter)])
                    setDia(MIME_model.components{1,i}, options.inlet.diameter);
                    MIME_model.components{1,12}.stations(1,1);
                    MIME_model.components{1,12}.stations(1,2);
                end
            elseif isa(MIME_model.components{1,i}, 'Fan_MIME')
                if MIME_model.components{1,i}.BPR ~= options.fan.BPR
                    disp(['BPR change to ' num2str(options.fan.BPR)])
                    setBPR(MIME_model.components{1,i}, options.fan.BPR);
                end
                if MIME_model.components{1,i}.PRC ~= options.fan.PRC || MIME_model.components{1,i}.PRD ~= options.fan.PRD
                    disp(['FPR changes to ' num2str(options.fan.PRC) ' and to ' num2str(options.fan.PRD)])
                    setFPR(MIME_model.components{1,i}, options.fan.PRC, options.fan.PRD);
                end
            end
        end
    end
    
    %% Run on-design calculation
    onDesignCalc(MIME_model);
    
    %% Set outputs
    F = MIME_model.F(1).F;
%     SFC = MIME_model.SFC(1).SFC;
    mdotf = MIME_model.SFC(1).mdotf;
end

