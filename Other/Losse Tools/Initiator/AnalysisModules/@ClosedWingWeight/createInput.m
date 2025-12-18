function [id] = createInput(obj,in)
%RUNEMWET Runs the EMWET program for a wing

slash = filesep;
delete([strcat('External',slash,'ClosedWingWeight',slash,'Input',slash) '*.txt']);
delete([strcat('External',slash,'ClosedWingWeight',slash,'Input',slash,'AirfoilData',slash) '*.DAT']);

Dir = strcat('External',slash,'ClosedWingWeight',slash,'Input',slash,'AirfoilData',slash);

%% Calculate parameters

Materials = Material(in.moduleInput.WingBoxMaterial);
%% Write Input file
id = randstr(10);

fid = fopen(strcat('External',slash,'ClosedWingWeight',slash,'Input',slash,id,'_input.txt'),'wt');

fprintf(fid,'%g %g %g\n',in.mach,in.airDensity,in.cruiseSpeed);
fprintf(fid,'%g %g %g\n',in.Reference.Area,in.Reference.Chord,in.Reference.Span);
fprintf(fid,'%g %g %g\n',in.weightResults.TotalCGHarmonic(1),in.weightResults.TotalCGHarmonic(2),in.weightResults.TotalCGHarmonic(3));
fprintf(fid,'%g %s\n',in.moduleInput.BeamElements,'quad');
fprintf(fid,'%g %g\n',in.weightResults.Total.MTOM*9.81,in.weightResults.Total.FM*9.81);
fprintf(fid,'%g %g %g %g %g %g\n',Materials.YoungModulus,Materials.ShearModulus,Materials.CompressiveYieldStrength,Materials.ShearStrength,Materials.Density,in.moduleInput.FoS);
fprintf(fid,'%g %g %g\n',in.weightResults.Total.MTOM*9.81,in.moduleInput.nMax,in.moduleInput.Trim);
fprintf(fid,'%g\n',in.moduleInput.RibPitch);
fprintf(fid,'%g\n',in.moduleInput.Torenbeek);

fclose(fid);

%% write Geometry File

fid = fopen(strcat('External',slash,'ClosedWingWeight',slash,'Input',slash,id,'_geom.txt'),'wt');
AirfoilList = cell(0);
if in.closedWing == 1
    if strcmpi(in.RearWingPosition,'VerticalTail')
        TailLoc = in.VerticalTail.Sections(end).Position;
        TailFlag = 0;
    else
        TailFlag = 1;
    end
end

for i = 1:length(in.Components)
    fprintf(fid,'%s\n','SURFACE');
    wing = in.Components{i};
    fprintf(fid,'%s\n',removeSpaces(wing.Name));
    fprintf(fid,'%s\n','SECTIONS');
    if i == 2
        wing1 = in.Components{1};
        wing3 = in.Components{3};
        y1=[];
        y3=[];
        for k = 1:length(wing1.Sections)
            y1 = cat(1,y1,wing1.Sections(k).Position(2));
        end
        for k = 1:length(wing3.Sections)
            y3 = cat(1,y3,wing3.Sections(k).Position(2));
        end
        [~, ixmax1] = max(y1);
        [~, ixmax3] = max(y3);
        Angles = wing.Sections(1).Orientation;
        Orientation = [0 0 1]*[ 0 0 0 ;...
            0 cosd(Angles(1)) sind(Angles(1));...
            0 -sind(Angles(1)) cosd(Angles(1))];
        airfoilName = matlab.lang.makeValidName(wing.Sections(1).Name);
        fprintf(fid,'%g %g %g %g %g %g %g %s %g %g %g\n',wing1.Sections(ixmax1).Position,wing1.Sections(ixmax1).Chord,wing.Sections(1).Twist,wing1.SparPositions,strcat(id,'_',airfoilName),Orientation);
        if ~contains(airfoilName, AirfoilList)
            AirfoilList = cat(1,AirfoilList,airfoilName);
            obj.writeAirfoil(Dir, wing.Sections(1), id);
        end
        Angles = wing.Sections(end).Orientation;
        Orientation = [0 0 1]*[ 0 0 0 ;...
            0 cosd(Angles(1)) sind(Angles(1));...
            0 -sind(Angles(1)) cosd(Angles(1))];
        airfoilName = matlab.lang.makeValidName(wing.Sections(end).Name);
        fprintf(fid,'%g %g %g %g %g %g %g %s %g %g %g\n',wing3.Sections(ixmax3).Position,wing3.Sections(ixmax3).Chord,wing.Sections(end).Twist,wing3.SparPositions,strcat(id,'_',airfoilName),Orientation);
        if ~contains(airfoilName, AirfoilList)
            AirfoilList = cat(1,AirfoilList,airfoilName);
            obj.writeAirfoil(Dir, wing.Sections(end), id);
        end
    else
        for j = 1:length(wing.Sections)
            Angles = wing.Sections(j).Orientation;
            Orientation = [0 0 1]*[ 0 0 0 ;...
                0 cosd(Angles(1)) sind(Angles(1));...
                0 -sind(Angles(1)) cosd(Angles(1))];
            airfoilName = matlab.lang.makeValidName(wing.Sections(j).Name);
            fprintf(fid,'%g %g %g %g %g %g %g %s %g %g %g\n',wing.Sections(j).Position,wing.Sections(j).Chord,wing.Sections(j).Twist,wing.SparPositions,strcat(id,'_',airfoilName),Orientation);
            if ~contains(airfoilName, AirfoilList)
                AirfoilList = cat(1,AirfoilList,airfoilName);
                obj.writeAirfoil(Dir, wing.Sections(j), id);
            end
        end
    end
    fprintf(fid,'%s\n','CONSTRAINTS');
    
    if isa(wing, 'Connector')
        N = 2;
    else
        N = length(wing.Sections);
    end
    
    for j = 1:N
        angles = [0,0,0];
        if in.closedWing == 0
            if j == 1 && i ==1
                constraint = 'clamped';
            elseif (i == length(in.Components) && j == length(wing.Sections))
                constraint = 'free';
            else
                constraint = 'pin';
            end
        else
            if j == 1 && i == 1
                constraint = 'clamped';
            elseif i == length(in.Components)
                if in.Components{i}.Sections(end).Position(2)-in.Components{i}.Sections(1).Position(2) > 0 % running outboard
                    if j == 1 && abs(TailLoc(2))>1e-3;
                        if strcmpi(in.RearWingPosition,'Fuselage')
                            constraint = 'clamped';
                        else
                            constraint = 'symmetry';
                        end
                    else
                        constraint = 'pin';
                    end
                    if TailFlag == 0 && (in.Components{i}.Sections(j).Position(2) >= TailLoc(2))
                        TailFlag = 1;
                        TailX = interp1([in.Components{i}.Sections(j-1).Position(2) in.Components{i}.Sections(j).Position(2)],...
                            [in.Components{i}.Sections(j-1).Position(1) in.Components{i}.Sections(j).Position(1)],TailLoc(2));
                        TailZ = interp1([in.Components{i}.Sections(j-1).Position(2) in.Components{i}.Sections(j).Position(2)],...
                            [in.Components{i}.Sections(j-1).Position(3) in.Components{i}.Sections(j).Position(3)],TailLoc(2));
                        fprintf(fid,'%g %g %g %s %g %g %g\n',[TailX,TailLoc(2),TailZ],'support',TailLoc - in.VerticalTail.Sections(end-1).Position);
                    end
                else % Running inboard
                    if j == length(wing.Sections) && abs(TailLoc(2))>1e-3;
                        if strcmpi(in.RearWingPosition,'Fuselage')
                            constraint = 'clamped';
                        else
                            constraint = 'symmetry';
                        end
                    else
                        constraint = 'pin';
                    end
                    if TailFlag == 0 && (in.Components{i}.Sections(j).Position(2) <= TailLoc(2))
                        TailFlag = 1;
                        TailX = interp1([in.Components{i}.Sections(j).Position(2) in.Components{i}.Sections(j+1).Position(2)],...
                            [in.Components{i}.Sections(j).Position(1) in.Components{i}.Sections(j+1).Position(1)],TailLoc(2));
                        TailZ = interp1([in.Components{i}.Sections(j).Position(2) in.Components{i}.Sections(j+1).Position(2)],...
                            [in.Components{i}.Sections(j).Position(3) in.Components{i}.Sections(j+1).Position(1)],TailLoc(3));
                        fprintf(fid,'%g %g %g %s %g %g %g\n',[TailX,TailLoc(2),TailZ],'support',TailLoc - in.VerticalTail.Sections(end-1).Position);
                    end
                end
            else
                constraint = 'pin';
            end
        end
        position = wing.Sections(j).Position;
        if i == 2
            if j ==1
                position = wing1.Sections(ixmax1).Position;
            else
                position = wing3.Sections(ixmax3).Position;
            end
        end
        fprintf(fid,'%g %g %g %s %g %g %g\n',position,constraint,angles);
    end
    if in.moduleInput.Trim == 1
        if strcmp(wing.Name,'FrontWing')
            fprintf(fid,'%s\n','CONTROL');
            spanwiseloc = in.moduleInput.elevPositBWFW;
            gain = in.moduleInput.elevGainBWFW;
            fprintf(fid,'%s %g %g %g %g\n','Elevator',spanwiseloc,gain,wing.SparPositions(end));
        elseif strcmp(wing.Name,'RearWing')
            fprintf(fid,'%s\n','CONTROL');
            spanwiseloc = in.moduleInput.elevPositBWRW;
            gain = in.moduleInput.elevGainBWRW;
            fprintf(fid,'%s %g %g %g %g\n','Elevator',spanwiseloc,gain,wing.SparPositions(end));
        end
    end
    if any(strcmpi(fieldnames(in.Components{i}),'FuelTank'))
        fprintf(fid,'%s\n','FUEL');
        fprintf(fid,'%g %g %g\n',wing.FuelTank.SpanPosition,wing.FuelTank.Mass*9.81);
    end
    fprintf(fid,'\n');
end

fclose(fid);

end
