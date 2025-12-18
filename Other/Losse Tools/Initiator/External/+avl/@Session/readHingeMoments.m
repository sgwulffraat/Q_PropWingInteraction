function result = readHingeMoments(self, dataString)

result = [];

controls = self.Geometry.getControls;

for idx = 1:length(controls)
    result.(controls{idx}) = str2double(regexp(dataString, ...
        ['(?<=' controls{idx} '\s*)[-\d.]*'], 'match', 'once'));
end

end