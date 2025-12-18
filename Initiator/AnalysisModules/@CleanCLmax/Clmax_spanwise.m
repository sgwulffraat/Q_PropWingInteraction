function [Clmax_dist,YClmax,Cla_mainsections] = Clmax_spanwise(obj,Input)

ATM = Atmosphere(Input.altitude);                                                % Obtain atmospheric properties at given altitude


% Get settings
airfoilDir = Input.airfoilDir;
NsubSections = Input.NsubSections;


Nsections = length(Input.Surface.Section);
N = Nsections+(Nsections-1)*NsubSections;

Clmax = zeros(1,N);
Y = zeros(1,N);

for i = 1:Nsections
    NumOfSweeps = Nsections-1;
    
    if NumOfSweeps ==1
        Mach = Input.Mach * cosd(Input.Surface.SweepQC);                    % Account for sweep
        chords = Input.Surface.Chords *cosd(Input.Surface.SweepQC);         % Account for sweep
    elseif NumOfSweeps >1 && i~=Nsections
        Mach = Input.Mach * cosd(Input.Surface.SweepQC(i));                    % Account for sweep
        chords = Input.Surface.Chords *cosd(Input.Surface.SweepQC(i));         % Account for sweep
    end
    
    Velocity =Mach * ATM.SpeedOfSound;                                  % Fluid velocity
    
    
    
    % first evaluate the main wing sections which are given in the .xml file
    AF = Airfoil(obj.Controller,Input.airfoilList{i});
    AFdata = AF.SourceData;
    % scale for thickness
    if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
        
        V = AFdata(:,2);
        if mod(length(V),2) == 0
            t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
        else
            t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
        end
        
        AFdata(:,2) = AFdata(:,2)*(Input.TcRatios(i)/t_c);
    end
    
    % calculate Reynolds number 10^-6 with local chord length
    Rc = (ATM.Density * Velocity * chords(i) / ATM.DynamicViscosity)*10^-6;    % Sweep corrected Reynolds number
    
    
    
    
    % Max Reynolds number in ESDU method is 9 million
    [afClmax,Cla] = obj.airfoilCLmax(AFdata,Rc,Mach);                                  % Sweep corrected Clmax
    
    Clmax(i + (i-1)*NsubSections) = afClmax;
    Y(i + (i-1)*NsubSections) = Input.SectionPosition(i);
    Re(i + (i-1)*NsubSections) = Rc;
    Cla_mainsections(i)= Cla;                                           %2D lift curve slope of the input airfoil sections
    
    
    
    if i < Nsections
        % get inboard and outboard sections
        inboardAF = AFdata;
        AFout = Airfoil(obj.Controller,Input.airfoilList{i+1});
        outboardAF = AFout.SourceData;
        
        if isfield(Input,'TcRatios') && ~isempty(Input.TcRatios)
            
            V = outboardAF(:,2);
            if mod(length(V),2) == 0
                t_c = max(abs(V(1:end/2) - fliplr(V(end/2+1:end))));
            else
                t_c = max(abs(V(1:floor(end/2)) - fliplr(V(ceil(end/2)+1:end))));
            end
            
            outboardAF(:,2) = outboardAF(:,2)*(Input.TcRatios(i+1)/t_c);
        end
        
        % resample to make sure both have equal number of points
        if  size(inboardAF,1)~= size(outboardAF,1)
            [iU,iV] = Loft.resampleSection(inboardAF(:,1),inboardAF(:,2),...
                zeros(size(inboardAF,1),1),size(inboardAF,1));
            [oU,oV] = Loft.resampleSection(outboardAF(:,1),outboardAF(:,2),...
                zeros(size(outboardAF,1),1),size(inboardAF,1));
        else
            
            [iU] =inboardAF(:,1);
            [iV] =inboardAF(:,2);
            [oU] = outboardAF(:,1);
            [oV] = outboardAF(:,2);
        end
        
        
        inboardChord = chords(i);
        outboardChord = chords(i+1);
        
        for j = 1:NsubSections
            % interpolate airfoil
            eta = 1/(NsubSections+1) * j;
            U = iU + eta*(oU-iU);
            V = iV + eta*(oV-iV);
            AFdata = [U V];
            
            % calculate local Reynolds number
            chord = inboardChord + eta*(outboardChord-inboardChord);        %Chord gets smaller in a linear fashion. inboardChord>outboardChord
            y = Input.SectionPosition(i) + eta*(Input.SectionPosition(i+1) -Input.SectionPosition(i)); % Spanwise position on the wing
            Rc = (ATM.Density * Velocity * chord / ATM.DynamicViscosity)*10^-6 ;    % Sweep corrected Reynolds number
            
            % Calculate airfoil CLmax
            [afClmax] = obj.airfoilCLmax(AFdata,Rc,Mach);
            Clmax(i + (i-1)*NsubSections + j) = afClmax;   % Sweep corrected Clmax
            Y(i + (i-1)*NsubSections + j) = y;
            Re(i + (i-1)*NsubSections + j) = Rc;
        end
    end
    
    
    
    
end

if sum(isnan(Clmax))~=0
    % fix possible errors in airfoil Clmax calculation
    Clmax(isnan(Clmax)) = interp1(Y(~isnan(Clmax)),Clmax(~isnan(Clmax)),Y(isnan(Clmax)),'linear','extrap');
end

Clmax_dist = Clmax;
YClmax = Y;
end


