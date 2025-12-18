%% Stringer optimization function
% In this MATLAB function an optimized stringer design is found for either 
% a blade (T) stringer or a channel (C) stringer under an axial tension and
% compression load.
%
% All references in the comments refer to the book 'Design and Analysis of
% Composite Structures' by Christos Kassapoglou (first edition, John Wiley
% & Sons, Ltd, 2010). The following notation is used to refer to certain
% parts in the book:
% (C#1 DR#2): chapter section #1, design rule number #2
% (C#1 p#2): chapter section #1, page #2
% (C#1 eq#2): chapter section #1, equation #2
%
% The following sketch shows the main dimensions of the blade stringer
% (T-stringer)
% 
%              |||   
%              |||   
%              ||| web: (height: b(2), lay-up: st.mem(2).des(:).layup,  
%              |||                       thickness: st.mem(2).des(:).t)
%              |||   
%              |||   
%   ==========================  flange: (width: b(1), 
%   ==========================           lay-up: st.mem(1).des(:).layup,
%                                          thickness: st.mem(2).des(:).t)
%
%
% And the following sketch shows the main dimensions of the channel 
% stringer (C-stringer):
% 
%   =========== upper flange: (width: b(3), lay-up: st.mem(3).des(:).layup,
%   ===========                              thickness: st.mem(3).des(:).t)
%   |||   
%   |||   
%   ||| web: (height: b(2), lay-up: st.mem(2).des(:).layup,   
%   |||                       thickness: st.mem(2).des(:).t)
%   |||   
%   |||   
%   =============  lower flange: (width: b(1), 
%   =============                 lay-up: st.mem(1).des(:).layup, 
%                                   thickness: st.mem(1).des(:).t)
%
% All input values should be SI units (meter-second-Newton).
%
% versions:
% v2: the tensile stringer is also optimized with fmincon, this would allow
% for easier adjustment (although the method is much slower than the
% previous version).
% v3: the routine has been rewritten in a function method which can be used
% in the fuselage frame optimization routine.
% v4: the function can now design a stringer for either a compressive or
% tensile load and checks the stringer to a given load of the other type.
% v5: the function now only performs the dual optimization method in which
% both a tensile and compressive force are taken into account and the
% associated contraints are all dealt with in the fmincon function.
% v6: added matlabfrag figures

% input
% stringers: a structure containing the following predefined properties of
% the stringer:
%         .shape: 'T' or 'C' shaped stringer
%         .limit_load: limit load in Newtons
%         .load_type: type of loading ('tension' or 'compression')
%         .join_method: method of joining of the stringer ('bonding'/
%                                                  'co-curing'/'fastening')
%         .L: length of the stringer in meters
%         .cbuck_col_ind: index of column buckling coefficient from table
%         .cbuck_ir_in: index of inter-rivet buckling coeff. from table
% ind_str: index determining which stringer in the stringers structure should
%          be optimized
% nogen: number of laminate generations to be analyzed in the optimization
% dgenmax: maximum difference between laminate generations of different 
%          members

function [stringer] = STRINGER_OPTIMIZER_v6(stringer,nogen,dgenmax)

%% Set input for the routine
% In this section of the routine all input variables are defined.

% Create workspace of optimization variables
load('Opt_Settings\opt_settings_stringer.mat')

%% Define stringer dependent variables
L = stringer.L;       % Length of the stringer (C11.4 DR22)
Ftot_limit = stringer.limit_loads;
% Calculate ultimate load with safety factor and limit load
Ftot = abs(Ftot_limit*1.5).*[1 -1];
shape = stringer.shape;     % stringer shape ('T' or 'C')
join_method = stringer.join_method; % method used for joining the stringer 
                                    % to the plate ('bonding'/'co-curing'/
                                    % 'fastening')
cbuck_col = cbucks_col(stringer.cbuck_col_ind);
% Inter-rivet buckling coefficient and minimal rivet spacing
if strcmp(join_method,'fastening')
    cbucks_ir = [1;   % countersunk fastener
                 3];  % protruding-head fastener
    cbuck_ir = cbucks_ir(stringer.cbuck_ir_ind);
else
    cbuck_ir = NaN;
end
% boolean on crippling considerations (C8.5.2 p202)
% crippling is only NOT considered if the compressive load is zero
if Ftot(2) == 0
    Bcrip = 0;
else
    Bcrip = 1;
end
% Set rivet diameter ratio (which is only needed if the stringer is
% fastened)
if strcmp(join_method,'fastening')
    min_s_riv = 20e-3;    % minimum rivet spacing (C8.7 p214)
    Dovert_rivet = 3;     % ratio between rivet diameter and laminate 
                          % thickness, should be 3 or higher (C11.2 DR8)
    Bfast = 1;            % boolean on whether 40% +/- 45's are required 
                          % from fastener considerations (C8.7 p214)
else
    min_s_riv = NaN;
    Bfast = 0;            % boolean on whether 40% +/- 45's are required 
                          % from fastener considerations (C8.7 p214)
end
if strcmp(shape,'C')
    layupshort3 = [45 0 90];
    midply3 = NaN;
end
%% Define optimization variables
% In this section the optimization variables are defined, like the laminate
% generations, the number of analyses needed and several storage vectors.

% Determine the different lay-up generations for each stiffener member.
% Laminates of (lower) flange
st.mem(1) = Stringers.getLayupGenerations(layupshort1,midply1,nogen,mat(5),...
                                load_type,shape,1,mintlam,perc10Rule,...
                                maxtplystacks,Bcrip,B45outside,Bfast);
                                  
% Laminates of web
st.mem(2) = Stringers.getLayupGenerations(layupshort2,midply2,nogen,mat(5),...
                                load_type,shape,2,mintlam,perc10Rule,...
                                maxtplystacks,Bcrip,B45outside,Bfast);
           
% Laminate of upper flange (only for C-stringer)
if strcmp(shape,'C')
    st.mem(3) = Stringers.getLayupGenerations(layupshort3,midply3,nogen,mat(5),...
                                    load_type,shape,3,mintlam,perc10Rule,...
                                    maxtplystacks,Bcrip,B45outside,Bfast);
end

%% Pre-compute laminate strengths
f_str = fETW*fBVID*fMAT; % knockdown factor for strength analysis

% Determine ply strengths with knockdown factors
tStart = tic;
strengths_kdf = strengths.*f_str;
for k = 1:length(st.mem)
    for i = 1:length(st.mem(k).des)
        layup1 = st.mem(k).des(i).layup;
        [ABD1, ~, ~, Q1] = Stringers.CLPTsymmetric(layup1, mat);
        st.mem(k).NxUltCom(i) = Stringers.getCompressiveStrength(ABD1(1:3,1:3),Q1,...
                                                    strengths_kdf,layup1);
                                                
        st.mem(k).NxUltTen(i) = Stringers.getTensileStrength(ABD1(1:3,1:3),Q1,...
                                                strengths_kdf,layup1);
    end
end
fprintf('Computing strengths took: %f s!\n', toc(tStart))

%% Compute total number of analyses
if strcmp(shape,'T')
    noan = nogen*(dgenmax*2+1)-(dgenmax^2+dgenmax);
elseif strcmp(shape,'C')
    % Construct initial noan_2D vector
    noan_2D = zeros(nogen,3);
    % For-loop to determine the index of the analyses needed at one level 
    % for each first generation.
    for g = 1:nogen
       noan_2D(g,1) = g-dgenmax;
       if noan_2D(g,1) < 1
           noan_2D(g,1) = 1;
       end
       noan_2D(g,2) = g+dgenmax;
       if noan_2D(g,2) > nogen
           noan_2D(g,2) = nogen;
       end
    end
    
    % Determine total number of generation at each 2D-line
    noan_2D(:,3) = noan_2D(:,2)-noan_2D(:,1)+1;
    % Determine total number of analysis needed   
    noan = sum(noan_2D(:,3).*noan_2D(:,3));
end

%% Predefine matrices which are inside the for-loop
weight = ones(noan,1)*NaN;
toverbcheck1 = ones(noan,1)*NaN;
toverbcheck2 = ones(noan,1)*NaN;
Rbcheck1= ones(noan,1)*NaN;

if strcmp(shape,'T')
    gencom = ones(noan,2)*NaN;
    widths = ones(noan,2)*NaN;
    constTenStr = ones(noan,2)*NaN;
    constComStr = ones(noan,3)*NaN;
elseif strcmp(shape,'C')
    gencom = ones(noan,3)*NaN;
    Rbcheck2 = ones(noan,1)*NaN;
    toverbcheck3 = ones(noan,1)*NaN;
    widths = ones(noan,3)*NaN;
    constTenStr = ones(noan,3)*NaN;
    constComStr = ones(noan,4)*NaN;
end

if strcmp(join_method,'fastening')
    D_rivets = ones(noan,1)*NaN;
    s_rivets = ones(noan,1)*NaN;
end

%% Main optimization for-loop
% Now the main optimization for-loop is started to find an optimal design
% for the given design method (1,2 or 3).
fprintf('Number of analyses to be performed: %d\n', noan)
for i=1:noan
    % Adjust the index of the generation of lay-up considered for each
    % member
    if i == 1 && strcmp(shape,'T')
        ind_fd = NaN; % index of first design found
        gen1 = 1;
        gen2 = 1;
        gen3 = inf;
    elseif i == 1 && strcmp(shape,'C')
        ind_fd = NaN; % index of first design found
        gen1 = 1; 
        gen2 = 1;
        gen3 = 1;
    elseif gen2 < gen1 + dgenmax && gen2 < nogen
        gen2 = gen2+1;
    elseif (gen2 == gen1 + dgenmax || gen2 == nogen) && strcmp(shape,'T')
        gen1 = gen1+1;
        gen2 = gen1-dgenmax;
        if gen2 <= 0
            gen2 = 1;
        end
    elseif (gen2 == gen1 + dgenmax || gen2 == nogen) && ...
                 gen3 < gen1+dgenmax && gen3 < nogen && strcmp(shape,'C')
        gen2 = gen1-dgenmax;
        if gen2 <= 0
            gen2 = 1;
        end
        gen3 = gen3+1;
    elseif (gen2 == gen1 + dgenmax || gen2 == nogen) && ...
           (gen3 == gen1 + dgenmax || gen3 == nogen) && strcmp(shape,'C')
       gen1 = gen1+1;
       gen2 = gen1-dgenmax;
       if gen2 <= 0
           gen2 = 1;
       end
       gen3 = gen1-dgenmax;
       if gen3 <= 0
           gen3 = 1;
       end
    end
    
    % Construct vector with thickness of members
    if strcmp(shape,'T')
        t = [st.mem(1).des(gen1).t st.mem(2).des(gen2).t];
    elseif strcmp(shape,'C')
        t =[st.mem(1).des(gen1).t st.mem(2).des(gen2).t st.mem(3).des(gen3).t]; 
    end

    % If stringer is fastened, then set a diameter for the rivet and
    % calculate the minimum flange width
    if strcmp(join_method,'fastening')
        D_rivet = Dovert_rivet*t(1);    % rivet diameter
        minbfla3 = 4*D_rivet+2.6e-3;    % minimum flange width 
                                        % (adjusted from C11.2 DR14)
    else
        D_rivet = NaN;
    end
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %-%        Determine initial member widths        %-%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Determine the initial width of the (lower) flange (dependent on 
    % joining method)
    if max(abs(Ftot)) < loadbound && (strcmp(join_method,'bonding') || ...
                                           strcmp(join_method,'co-curing'))
        if strcmp(shape,'T')
            b0(1) = 2*minbfla1;
        elseif strcmp(shape,'C')
            b0(1) = minbfla1;
        end
    elseif max(abs(Ftot)) >= loadbound && (strcmp(join_method,'bonding') || ...
                                           strcmp(join_method,'co-curing'))
        if strcmp(shape,'T')
            b0(1) = 2*minbfla2;
        elseif strcmp(shape,'C')
            b0(1) = minbfla2;
        end
    elseif strcmp(join_method,'fastening')
        if strcmp(shape,'T')
            b0(1) = 2*minbfla3;
        elseif strcmp(shape,'C')
            b0(1) = minbfla3;
        end
    end

    % Determine the initial height of the web
    b0(2) = minbweb;

    % Calculate initial width of the upper flange for C-stringer
    if strcmp(shape,'C')
        if max(abs(Ftot)) < loadbound
            b0(3) = minbfla1;
        elseif max(abs(Ftot)) >= loadbound
            b0(3) = minbfla2;
        end
    end
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %-%      Set general optimization settings        %-%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Set lower bounds for the stringer element widths
    lb(1) = b0(1);
    lb(2) = b0(2);

    % Set upper bound for stringer element widths
    ub(1) = b_ub;
    ub(2) = b_ub;

    % Also set bounds for the upper flange of the channel stringer
    if strcmp(shape,'C')
        lb(3) = b0(3);
        ub(3) = b_ub;
    end
    
    % Set linear inequality constraints for maximum
    % thickness-over-widhth ratio and for the channel stringer to make
    % sure the upper flange is not wider than the lower flange
    if strcmp(shape,'T')
        Aineq = [-percmaxtofb 0; 
                 0            -percmaxtofb];
        bineq = [-100*t(1); -100*t(2)];
    elseif strcmp(shape,'C')
        Aineq = [-1           0            1; 
                 -percmaxtofb 0            0; 
                  0           -percmaxtofb 0;
                  0           0            -percmaxtofb];
        bineq = [0; -100*t(1); -100*t(2); -100*t(3)];
    end
    
    % Set linear equality constraints (empty matrix and vector)
    Aeq = [];
    beq = [];
        
    % Set lay-up of the third member to empty matrix for the T-stringer
    if strcmp(shape,'T')
        gen3 = 1;
        st.mem(3).des(gen3).layup = [];
        NxUltTen(1) = st.mem(1).NxUltTen(gen1);
        NxUltTen(2) = st.mem(2).NxUltTen(gen2);
        NxUltCom(1) = st.mem(1).NxUltCom(gen1);
        NxUltCom(2) = st.mem(2).NxUltCom(gen2);
    else
        NxUltTen(1) = st.mem(1).NxUltTen(gen1);
        NxUltTen(2) = st.mem(2).NxUltTen(gen2);
        NxUltTen(3) = st.mem(3).NxUltTen(gen3);
        NxUltCom(1) = st.mem(1).NxUltCom(gen1);
        NxUltCom(2) = st.mem(2).NxUltCom(gen2);
        NxUltCom(3) = st.mem(3).NxUltCom(gen3);
    end

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %-% Optimization for stringer under dual loading  %-%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    % Perform optimization
    [bopt,~,exitflag] = fmincon(@(b) Stringers.weight_obj(b,t,mat(6)),...
                                b0,...
                                Aineq,bineq,Aeq,beq,...
                                lb,ub,...
                                @(b) Stringers.analyzeStringerDual(shape,...
                                join_method,b,L,...
                                st.mem(1).des(gen1).layup,...
                                st.mem(2).des(gen2).layup,...
                                st.mem(3).des(gen3).layup,mat,...
                                Ftot,cbuck_col,...
                                cbuck_ir,min_s_riv,...
                                NxUltTen,NxUltCom),...
                                options);     
    % Store design found
    if exitflag > 0 && strcmp(shape,'T')
        b(1) = bopt(1);
        b(2) = bopt(2);
        if isnan(ind_fd)
            ind_fd = i;
        end
    elseif exitflag > 0 && strcmp(shape,'C')
        b(1) = bopt(1);
        b(2) = bopt(2);
        b(3) = bopt(3);
        if isnan(ind_fd)
            ind_fd = i;
        end
    elseif exitflag <= 0 && strcmp(shape,'T')
        b(1) = inf;
        b(2) = inf;
    elseif exitflag <= 0 && strcmp(shape,'C')
        b(1) = inf;
        b(2) = inf;
        b(3) = inf;
    end

    % Calculate weight of the stringer
    weightopt = sum(b.*t)*stringer.L*mat(6);

    % Store constraint values for the found optimal subdesign
    constTenStr(i,:) = ...
      Stringers.analyzeStringerTens_v2(shape,b,st.mem(1).des(gen1).layup,...
                             st.mem(2).des(gen2).layup,...
                             st.mem(3).des(gen3).layup,mat,Ftot(1),...
                             NxUltTen);
    constComStr(i,:) = Stringers.analyzeStringerComp(shape,...
                                      join_method,b,L,...
                                      st.mem(1).des(gen1).layup,...
                                      st.mem(2).des(gen2).layup,...
                                      st.mem(3).des(gen3).layup,mat,...
                                      Ftot(2),cbuck_col,...
                                      cbuck_ir,min_s_riv,NxUltCom);

    % Store the rivet spacing
    if strcmp(join_method,'fastening')
        s_rivets(i) = ...
        getRivetSpacing(shape,join_method,b,st.mem(1).des(gen1).layup,...
                                           st.mem(2).des(gen2).layup,...
                                           st.mem(3).des(gen3).layup,mat,...
                                           Ftot(2),strengths,fKD,cbuck_ir,...
                                           min_s_riv,D_rivet);
    end
        
    % Set figure number for graphical representation
    if B_disp_all_designs == 1
        figNo = i;
    else
        figNo = 0;
    end

    if ~isnan(ind_fd)  && B_disp_figures == 1
        % Make a graphical representation of the subdesign
        drawStringer(shape,join_method,D_rivet,...
                          st.mem(1).des(gen1).layup,...
                          st.mem(2).des(gen2).layup,...
                          st.mem(3).des(gen3).layup,bopt,mat(5),figNo);
    end    

    % Store important variables in vectors/matrices
    weight(i) = weightopt;
    Rbcheck1(i)= b(2)/b(1);
    toverbcheck1(i) = t(1)/b(1)*100;
    toverbcheck2(i) = t(2)/b(2)*100;    

    if strcmp(shape,'T')
        gencom(i,:) = [gen1 gen2];
        widths(i,:) = [b(1) b(2)];
    elseif strcmp(shape,'C')
        gencom(i,:) = [gen1 gen2 gen3];
        widths(i,:) = [b(1) b(2) b(3)];
        Rbcheck2(i)= b(3)/b(1);
        toverbcheck3(i) = t(3)/b(3)*100;
    end
    
    if strcmp(join_method,'fastening')
        D_rivets(i) = D_rivet;
    end
   
end

%% Get the optimum design from the analyzed options
% In this part the optimum design is selected and the appropriate output is
% created.

% Select optimum design
[stringer.weight ind] = min(weight);
opt_gen1 = gencom(ind,1);
opt_gen2 = gencom(ind,2);

% Give warning if not a single possible design could be found with the
% design method used
if isinf(stringer.weight)
     fprintf('Optimization routine finished...\n')
     fprintf('Warning! No optimum subdesigns could be found.\n')
%      fprintf(['Increase the maximum number of generations and/or change '...
%           'the initial laminates.'])
end
% Get properties of the optimum design
stringer.layupshort1 = st.mem(1).des(opt_gen1).layupshort;
stringer.layupshort2 = st.mem(2).des(opt_gen2).layupshort;
stringer.midply1 = st.mem(1).des(opt_gen1).midply;
stringer.midply2 = st.mem(2).des(opt_gen2).midply;
stringer.layup1 = st.mem(1).des(opt_gen1).layup;
stringer.layup2 = st.mem(2).des(opt_gen2).layup;
stringer.b1 = widths(ind,1);
stringer.b2 = widths(ind,2);
stringer.t1 = st.mem(1).des(opt_gen1).t;
stringer.t2 = st.mem(2).des(opt_gen2).t;
stringer.bs = [stringer.b1 stringer.b2];
stringer.const_mem1 = max([constTenStr(ind,1) ...
                                                      constComStr(ind,1)]);
stringer.const_mem2 = max([constTenStr(ind,2) ...
                                                      constComStr(ind,2)]);   
if strcmp(shape,'C')
    opt_gen3 = gencom(ind,3);
    stringer.layupshort3 = st.mem(3).des(opt_gen3).layupshort;
    stringer.midply3 = st.mem(3).des(opt_gen3).midply;
    stringer.layup3 = st.mem(3).des(opt_gen3).layup;
    stringer.b3 = widths(ind,3);
    stringer.t3 = st.mem(3).des(opt_gen3).t;
    stringer.bs(3) = stringer.b3;
    stringer.const_mem3 = max([constTenStr(ind,3) ...
                                                      constComStr(ind,3)]); 
    stringer.const_col_buck = constComStr(ind,4);
elseif strcmp(shape,'T')
    stringer.const_col_buck = constComStr(ind,3);
end

if strcmp(join_method,'fastening')
    stringer.D_rivet = D_rivets(ind);
    stringer.s_rivet = s_rivets(ind);
else
    stringer.D_rivet = NaN;
    stringer.s_rivet = NaN;
end
stringer.design_method = 'dual';

% Make a graphical representation of the optimum design
if B_disp_all_designs == 0 && B_disp_figures == 1
    figNo = figNo+1;
    if strcmp(shape,'T')
        drawStringer(shape,join_method,stringer.D_rivet,...
                    stringer.layup1,stringer.layup2,...
                                   NaN,stringer.bs,mat(5),figNo);
    elseif strcmp(shape,'C')
        drawStringer(shape,join_method,stringer.D_rivet,...
                    stringer.layup1,stringer.layup2,...
             stringer.layup3,stringer.bs,mat(5),figNo);
    end
end

falseflag = 0;
if falseflag > 0
    % Set filename for output
    if B_manual_mode == 1
        filename = ['manual' shape 'stringer'];    
    else
        filename = [shape 'stringer'];
    end
    fn_txt = [filename '-00-optDesignOutput.txt'];

    % Clear txt-file if it already exists from previous analysis
    dlmwrite(fn_txt,'  ','delimiter','','-append')
    delete(fn_txt)

    % Create output ASCII file
    dlmwrite(fn_txt,'OVERVIEW OPTIMUM DESIGN','delimiter','','-append')  
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,'Optimization settings','delimiter','','-append')
    dlmwrite(fn_txt,['number of generations: ' num2str(nogen)],'delimiter',...
                                                                  '','-append')
    dlmwrite(fn_txt,['max. gen. difference:  ' num2str(dgenmax)],'delimiter',...
                                                                  '','-append')
    dlmwrite(fn_txt,['initial short lay-up1: [' num2str(layupshort1) ']'],...
                                                      'delimiter','','-append')
    dlmwrite(fn_txt,['initial midply1:       ' num2str(midply1)],'delimiter',...
                                                                  '','-append')
    dlmwrite(fn_txt,['initial short lay-up2: [' num2str(layupshort2) ']'],...
                                                      'delimiter','','-append')
    dlmwrite(fn_txt,['initial midply2:       ' num2str(midply2)],...
                                                      'delimiter','','-append')
    if strcmp(shape,'C')
        dlmwrite(fn_txt,['initial short lay-up3: [' num2str(layupshort3) ...
                                                 ']'],'delimiter','','-append')
        dlmwrite(fn_txt,['initial midply3:       ' num2str(midply3)],...
                                                      'delimiter','','-append')
    end
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,'General properties','delimiter','','-append')
    dlmwrite(fn_txt,['stringer shape:        ' shape],'delimiter','','-append')
    dlmwrite(fn_txt,['joining method:        ' join_method],'delimiter','',...
                                                                     '-append')
    dlmwrite(fn_txt,['optimum design number: ' num2str(ind)],'delimiter','',...
                                                                     '-append')
    dlmwrite(fn_txt,['applied limit loads:   ' num2str(Ftot_limit(1)/1000) ...
         '/-' num2str(abs(Ftot_limit(2))/1000) ' kN'],'delimiter','','-append')
    dlmwrite(fn_txt,['ultimate loads:        ' num2str(Ftot(1)/1000) '/-' ...
                    num2str(abs(Ftot(2))/1000) ' kN'],'delimiter','','-append')
    dlmwrite(fn_txt,['weight:                ' num2str(...
                    stringer.weight) ' kg'],'delimiter','','-append')
    dlmwrite(fn_txt,['length:                ' num2str(stringer.L)...
                                                ' m'],'delimiter','','-append')
    dlmwrite(fn_txt,['column buckling const: ' num2str(...
                  stringer.const_col_buck)],'delimiter','','-append')
    dlmwrite(fn_txt,['used design method:    ' ...
                    stringer.design_method],'delimiter','','-append')
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,'Flange properties (lower)','delimiter','','-append')
    dlmwrite(fn_txt,['flange width (lower): ' num2str(...
                   stringer.b1*1000) ' mm'],'delimiter','','-append')
    dlmwrite(fn_txt,['lay-up generation:    ' num2str(opt_gen1)],...
                                                      'delimiter','','-append')
    dlmwrite(fn_txt,['lay-up (short):       [' num2str(...
                stringer.layupshort1) ' ]'],'delimiter','','-append')
    dlmwrite(fn_txt,['midply:               ' num2str(...
                  stringer.midply1) ' deg'],'delimiter','','-append')
    dlmwrite(fn_txt,['thickness:            ' num2str(...
                   stringer.t1*1000) ' mm'],'delimiter','','-append')
    dlmwrite(fn_txt,['max. constraint value:     ' num2str(...
                      stringer.const_mem1)],'delimiter','','-append')
    if strcmp(join_method,'fastening')
        dlmwrite(fn_txt,['rivet diameter:       ' num2str(...
              stringer.D_rivet*1000) ' mm'],'delimiter','','-append')
        dlmwrite(fn_txt,['rivet spacing:        ' num2str(...
              stringer.s_rivet*1000) ' mm'],'delimiter','','-append')
    end
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,'Web properties','delimiter','','-append')
    dlmwrite(fn_txt,['web height:           ' num2str(...
                   stringer.b2*1000) ' mm'],'delimiter','','-append')
    dlmwrite(fn_txt,['lay-up generation:    ' num2str(...
                                           opt_gen2)],'delimiter','','-append')
    dlmwrite(fn_txt,['lay-up (short):       [' num2str(...
                stringer.layupshort2) ' ]'],'delimiter','','-append')
    dlmwrite(fn_txt,['midply:               ' num2str(...
                  stringer.midply2) ' deg'],'delimiter','','-append')
    dlmwrite(fn_txt,['thickness:            ' num2str(...
                   stringer.t2*1000) ' mm'],'delimiter','','-append')
    dlmwrite(fn_txt,['max. constraint value:     ' num2str(...
                      stringer.const_mem2)],'delimiter','','-append')
    if strcmp(shape,'C')
        dlmwrite(fn_txt,' ','delimiter','','-append')
        dlmwrite(fn_txt,'Flange properties (upper)','delimiter','','-append')
        dlmwrite(fn_txt,['flange width (upper): ' num2str(...
                   stringer.b3*1000) ' mm'],'delimiter','','-append')
        dlmwrite(fn_txt,['lay-up generation:    ' num2str(...
                                           opt_gen3)],'delimiter','','-append')
        dlmwrite(fn_txt,['lay-up (short):       [' num2str(...
                stringer.layupshort3) ' ]'],'delimiter','','-append')
        dlmwrite(fn_txt,['midply:               ' num2str(...
                  stringer.midply3) ' deg'],'delimiter','','-append')
        dlmwrite(fn_txt,['thickness:            ' num2str(...
                   stringer.t3*1000) ' mm'],'delimiter','','-append') 
        dlmwrite(fn_txt,['max. constraint value:     ' num2str(...
                      stringer.const_mem3)],'delimiter','','-append')
    end
end

if B_disp_exceloutput == 1
    % Make new filename for excel output
    fn_txt = [filename '-00-optDesignOutputExcel.txt'];
    % Clear txt-file if it already exists from previous analysis
    dlmwrite(fn_txt,'  ','delimiter','','-append')
    delete(fn_txt)
    % Write excel output
    dlmwrite(fn_txt,'EXCEL OUTPUT','delimiter','','-append')
    dlmwrite(fn_txt,nogen,'delimiter','','-append')
    dlmwrite(fn_txt,dgenmax,'delimiter','','-append')
    dlmwrite(fn_txt,layupshort1,'delimiter',' ','-append')
    dlmwrite(fn_txt,midply1,'delimiter','','-append')
    dlmwrite(fn_txt,layupshort2,'delimiter',' ','-append')
    dlmwrite(fn_txt,midply2,'delimiter','','-append')
    if strcmp(shape,'C')
        dlmwrite(fn_txt,layupshort3,'delimiter',' ','-append')
        dlmwrite(fn_txt,midply3,'delimiter','','-append')
    end
    dlmwrite(fn_txt,'  ','delimiter','','-append')
    dlmwrite(fn_txt,shape,'delimiter','','-append')
    dlmwrite(fn_txt,join_method,'delimiter','','-append')
    dlmwrite(fn_txt,ind,'delimiter','','-append')
    dlmwrite(fn_txt,[num2str(Ftot_limit(1)/1000) '/-' num2str(abs(...
                            Ftot_limit(2))/1000)],'delimiter','','-append')
    dlmwrite(fn_txt,[num2str(Ftot(1)/1000) '/-' num2str(abs(...
                                  Ftot(2))/1000)],'delimiter','','-append')
    dlmwrite(fn_txt,stringer.weight,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.L,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.const_col_buck,'delimiter','',...
                                                                 '-append')
    dlmwrite(fn_txt,stringer.design_method,'delimiter','',...
                                                                 '-append')
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,stringer.b1*1000,'delimiter','','-append')
    dlmwrite(fn_txt,opt_gen1,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.layupshort1,'delimiter',' ',...
                                                                 '-append')
    dlmwrite(fn_txt,stringer.midply1,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.t1*1000,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.const_mem1,'delimiter','','-append')
    if strcmp(join_method,'fastening')
        dlmwrite(fn_txt,stringer.D_rivet*1000,'delimiter','',...
                                                                 '-append')
        dlmwrite(fn_txt,stringer.s_rivet*1000,'delimiter','',...
                                                                 '-append')
    end
    dlmwrite(fn_txt,' ','delimiter','','-append')
    dlmwrite(fn_txt,stringer.b2*1000,'delimiter','','-append')
    dlmwrite(fn_txt,opt_gen2,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.layupshort2,'delimiter',' ',...
                                                                 '-append')
    dlmwrite(fn_txt,stringer.midply2,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.t2*1000,'delimiter','','-append')
    dlmwrite(fn_txt,stringer.const_mem2,'delimiter','','-append')
    if strcmp(shape,'C')
        dlmwrite(fn_txt,' ','delimiter','','-append')
        dlmwrite(fn_txt,stringer.b3*1000,'delimiter','',...
                                                                 '-append')
        dlmwrite(fn_txt,opt_gen3,'delimiter','','-append')
        dlmwrite(fn_txt,stringer.layupshort3,'delimiter',' ',...
                                                                 '-append')
        dlmwrite(fn_txt,stringer.midply3,'delimiter','',...
                                                                 '-append')
        dlmwrite(fn_txt,stringer.t3*1000,'delimiter','',...
                                                                 '-append') 
        dlmwrite(fn_txt,stringer.const_mem3,'delimiter','',...
                                                                 '-append')
    end    
end

% Open the output file in the MATLAB editor
if B_disp_output == 1
    open(fn_txt)
end

% Create plots with overview of optimized stringer subdesigns 
if B_manual_mode == 0 && B_disp_figures == 1
    % settings for figure size
    xSize = 11; ySize = 9;
    Xplot = 0; Yplot = 1;
    
    % Subdesigns weight plot
    figNo = figNo+1;
    figure(figNo)
    hold on
    title('Weight of the different designs')
    plot(ind_fd:i,weight(ind_fd:end),'bx')
    xlabel('design number')
    ylabel('weight [kg]')
    set(gcf,'PaperUnits','centimeters','Units','centimeters')
    set(gcf,'Position',[Xplot Yplot xSize ySize])
    hold off

    % Width ratio plot
    figNo = figNo+1;
    figure(figNo)
    hold on
    title('Width ratio of the stringer members for the different designs')
    plot(ind_fd:i,Rbcheck1(ind_fd:end),'ro')
    legend('web height / flange width','Location','Best')
    if strcmp(shape,'C')
        plot(ind_fd:i,Rbcheck2(ind_fd:end),'m*')
        legend('web height / lower flange width',...
               'upper flange width / lower flange width','Location','Best')
    end
    xlabel('design number')
    ylabel('width ratio')
    set(gcf,'PaperUnits','centimeters','Units','centimeters')
    set(gcf,'Position',[Xplot Yplot xSize ySize])
    hold off
    
    % Thickness-width percentage plot
    figNo = figNo+1;
    figure(figNo)
    hold on
    title(['Thickness-width percentage of the stringer members for the ' ...
            'different designs'])
    plot(ind_fd:i,toverbcheck1(ind_fd:end),'bx',...
         ind_fd:i,toverbcheck2(ind_fd:end),'ro')
    legend('flange','web','Location','Best')
    if strcmp(shape,'C')
        plot(ind_fd:i,toverbcheck3(ind_fd:end),'m+')
        legend('lower flange','web','upper flange','Location','Best')
    end
    xlabel('design number')
    ylabel('thickness-width percentage')
    set(gcf,'PaperUnits','centimeters','Units','centimeters')
    set(gcf,'Position',[Xplot Yplot xSize ySize])    
    hold off

    % Make a plot with the inequality constraint values
    figNo = figNo+1;
    figure(figNo)
    hold on
    title('Constraint values for the different subdesigns')
    plot(ind_fd:i,constTenStr(ind_fd:end,1),'bo',...
                                   ind_fd:i,constTenStr(ind_fd:end,2),'bx')
    if strcmp(shape,'C')
            plot(ind_fd:i,constTenStr(ind_fd:end,3),'b+')
    end
    if (strcmp(join_method,'bonding') || strcmp(join_method,'co-curing'))   
        leg_str_mem1 = 'flange (compression crippling/strength)';
    elseif strcmp(join_method,'fastening')
        leg_str_mem1 = ['flange (compression inter-rivet ' ...
                                           'buckling/crippling/strength)'];
    end
    plot(ind_fd:i,constComStr(ind_fd:end,1),'r*',...
         ind_fd:i,constComStr(ind_fd:end,2),'rs')
    if strcmp(shape,'T')
        plot(ind_fd:i,constComStr(ind_fd:end,3),'k^')
    elseif strcmp(shape,'C')
        plot(ind_fd:i,constComStr(ind_fd:end,3),'rd',...
             ind_fd:i,constComStr(ind_fd:end,4),'k^')
    end
    if strcmp(shape,'T')
        legend('flange (tension strength)',...
               'web (tension strength)',...
               leg_str_mem1,...
               'web (compression crippling/strength)',...
               'column buckling',...
               'Location','SouthOutside')
    elseif strcmp(shape,'C')
        legend('lower flange (tension strength)',...
               'web (tension strength)',...
               'upper flange (tension strength)',...
               leg_str_mem1,...
               'web (compression crippling/strength)',...
               'upper flange (compression crippling/strength)',...
               'column buckling',...
               'Location','SouthOutside')

    end
xlabel('design number')
ylabel('constraint values')
set(gcf,'PaperUnits','centimeters','Units','centimeters')
set(gcf,'Position',[Xplot Yplot xSize ySize])
hold off
end

% Make a plot with the rivet spacing
if strcmp(join_method,'fastening') && B_manual_mode == 0 ...
                                                     && B_disp_figures == 1
    figNo = figNo+1;
    figure(figNo)
    hold on
    title('Rivet spacing for the different designs')
    plot(ind_fd:i,s_rivets(ind_fd:end).*1000,'mo')
    xlabel('design number')
    ylabel('rivet spacing [mm]')
    set(gcf,'PaperUnits','centimeters','Units','centimeters')
    set(gcf,'Position',[Xplot Yplot xSize ySize])    
    hold off
end

% Save plots
if B_save_figures == 1 && B_manual_mode == 0 && B_disp_figures == 1
    if strcmp(join_method,'fastening')
        matlabfrag([filename '-06-subRivetSpacing'],'handle',figNo)
        figNo = figNo-1;
    end
    disp('Save figures...')
    matlabfrag([filename '-02-subWeights'],'handle',figNo-3) 
    matlabfrag([filename '-03-subWidthRatios'],'handle',figNo-2) 
    matlabfrag([filename '-04-subToverBperc'],'handle',figNo-1)
    matlabfrag([filename '-05-subConstraints'],'handle',figNo)
end

% Save graphical representation of optimum stringer
if B_save_figures == 1 && B_disp_all_designs == 0  && B_disp_figures == 1
    print(figNo-4,'-depsc',[filename '-01-optDesignSketch']) 
elseif B_save_figures == 1 && B_disp_all_designs == 1  ...
                                                     && B_disp_figures == 1
    print(ind,'-depsc',[filename '-01-optDesignSketch'])
end

end