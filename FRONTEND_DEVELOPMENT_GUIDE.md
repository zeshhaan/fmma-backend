# 📱🌐 FMMA Frontend Development Guide

## 🎯 Overview
Complete guide for building **React Web Dashboard** and **Expo Mobile App** using our RPC-only backend with TanStack Query integration.

---

## 🚀 Quick Start

### 📦 Required Dependencies

**React Web App:**
```bash
npm install @tanstack/react-query @tanstack/react-query-devtools
npm install react react-dom @types/react @types/react-dom
npm install typescript vite tailwindcss
```

**Expo Mobile App:**
```bash
npx create-expo-app@latest FMMAMobile --template typescript
cd FMMAMobile
npm install @tanstack/react-query expo-location expo-local-authentication
npm install expo-barcode-scanner expo-device expo-application
```

### 🔧 Setup TanStack Query (Both Apps)

**1. Create Query Client:**
```typescript
// src/lib/queryClient.ts
import { QueryClient } from '@tanstack/react-query';

export const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 5 * 60 * 1000, // 5 minutes
      retry: 3,
      refetchOnWindowFocus: false,
    },
    mutations: {
      retry: 1,
    },
  },
});
```

**2. App Provider Setup:**
```typescript
// App.tsx (React) or App.tsx (Expo)
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { ReactQueryDevtools } from '@tanstack/react-query-devtools';
import { queryClient } from './lib/queryClient';

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      {/* Your app components */}
      <ReactQueryDevtools initialIsOpen={false} />
    </QueryClientProvider>
  );
}
```

**3. Copy RPC Types:**
```bash
# Copy the generated types to your project
cp /path/to/backend/assets/js/ash_rpc.ts ./src/lib/ash_rpc.ts
```

---

## 🌐 React Web Dashboard Features

### 👨‍💼 Admin Dashboard Components

**1. Organization Hierarchy Manager:**
```typescript
// src/components/OrganizationManager.tsx
import { useQuery, useMutation } from '@tanstack/react-query';
import { listProvinces, createCluster, listClusters } from '../lib/ash_rpc';

export function OrganizationManager() {
  // Fetch provinces
  const { data: provinces, isLoading } = useQuery({
    queryKey: ['provinces'],
    queryFn: () => listProvinces({
      fields: ['id', 'name', 'code', 'description']
    })
  });

  // Fetch clusters for selected province
  const [selectedProvince, setSelectedProvince] = useState<string>('');
  const { data: clusters } = useQuery({
    queryKey: ['clusters', selectedProvince],
    queryFn: () => getClustersByProvince({
      input: { provinceId: selectedProvince },
      fields: ['id', 'name', 'code']
    }),
    enabled: !!selectedProvince,
  });

  // Create new cluster
  const createClusterMutation = useMutation({
    mutationFn: (clusterData: any) => createCluster({
      input: clusterData,
      fields: ['id', 'name', 'code']
    }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['clusters'] });
    }
  });

  return (
    <div className="space-y-6">
      <h2 className="text-2xl font-bold">Organization Management</h2>
      
      {/* Province Selection */}
      <select 
        value={selectedProvince} 
        onChange={(e) => setSelectedProvince(e.target.value)}
        className="w-full p-2 border rounded"
      >
        <option value="">Select Province</option>
        {provinces?.data.map(province => (
          <option key={province.id} value={province.id}>
            {province.name} ({province.code})
          </option>
        ))}
      </select>

      {/* Clusters Grid */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        {clusters?.data.map(cluster => (
          <div key={cluster.id} className="p-4 border rounded bg-white shadow">
            <h3 className="font-semibold">{cluster.name}</h3>
            <p className="text-sm text-gray-600">{cluster.code}</p>
          </div>
        ))}
      </div>
      
      {/* Add Cluster Button */}
      <button 
        onClick={() => createClusterMutation.mutate({
          name: 'New Cluster',
          code: 'C' + String(clusters?.data.length + 1).padStart(2, '0'),
          provinceId: selectedProvince
        })}
        disabled={createClusterMutation.isPending}
        className="px-4 py-2 bg-blue-600 text-white rounded hover:bg-blue-700"
      >
        {createClusterMutation.isPending ? 'Creating...' : 'Add Cluster'}
      </button>
    </div>
  );
}
```

**2. School Management with Template Assignment:**
```typescript
// src/components/SchoolManager.tsx
import { useQuery, useMutation } from '@tanstack/react-query';
import { listSchools, listLayoutTemplates, generateQrCode } from '../lib/ash_rpc';

export function SchoolManager() {
  // Fetch schools with deep hierarchy
  const { data: schools, isLoading } = useQuery({
    queryKey: ['schools'],
    queryFn: () => listSchools({
      fields: [
        'id', 'name', 'code', 'qrCode', 'latitude', 'longitude',
        {
          group: ['name', 'code', {
            cluster: ['name', 'code', {
              province: ['name', 'code']
            }]
          }],
          layoutTemplate: ['name', 'code', 'schoolType']
        }
      ]
    })
  });

  // Fetch available templates
  const { data: templates } = useQuery({
    queryKey: ['layout-templates'],
    queryFn: () => listLayoutTemplates({
      fields: ['id', 'name', 'code', 'schoolType', 'capacityStudents']
    })
  });

  // Generate QR code for school
  const generateQRMutation = useMutation({
    mutationFn: (schoolId: string) => generateQrCode({
      primaryKey: schoolId,
      fields: ['id', 'qrCode']
    }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['schools'] });
    }
  });

  return (
    <div className="space-y-6">
      <h2 className="text-2xl font-bold">School Management</h2>
      
      {/* Schools Table */}
      <div className="overflow-x-auto">
        <table className="w-full border-collapse border">
          <thead>
            <tr className="bg-gray-100">
              <th className="border p-2">School Name</th>
              <th className="border p-2">Code</th>
              <th className="border p-2">Template</th>
              <th className="border p-2">Location</th>
              <th className="border p-2">QR Code</th>
              <th className="border p-2">Actions</th>
            </tr>
          </thead>
          <tbody>
            {schools?.data.map(school => (
              <tr key={school.id}>
                <td className="border p-2">{school.name}</td>
                <td className="border p-2">{school.code}</td>
                <td className="border p-2">
                  {school.layoutTemplate?.name || 'No template'}
                </td>
                <td className="border p-2">
                  {school.group?.cluster?.province?.name} → 
                  {school.group?.cluster?.name} → 
                  {school.group?.name}
                </td>
                <td className="border p-2">
                  {school.qrCode ? (
                    <span className="text-green-600 font-mono text-xs">
                      {school.qrCode}
                    </span>
                  ) : (
                    <button 
                      onClick={() => generateQRMutation.mutate(school.id)}
                      className="text-blue-600 hover:underline"
                    >
                      Generate QR
                    </button>
                  )}
                </td>
                <td className="border p-2">
                  <button className="text-blue-600 hover:underline mr-2">
                    Edit
                  </button>
                  <button className="text-green-600 hover:underline">
                    View
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
```

**3. Real-time Inspection Dashboard:**
```typescript
// src/components/InspectionDashboard.tsx
import { useQuery } from '@tanstack/react-query';
import { listInspections, listTaskAssignments } from '../lib/ash_rpc';

export function InspectionDashboard() {
  // Real-time inspection monitoring
  const { data: activeInspections } = useQuery({
    queryKey: ['inspections', 'active'],
    queryFn: () => listInspections({
      fields: [
        'id', 'status', 'startedAt', 'completionPercentage', 'defectsFound',
        {
          inspector: ['firstName', 'lastName', 'employeeId'],
          school: ['name', 'address'],
          taskAssignment: ['assignmentType', 'priorityLevel']
        }
      ],
      filter: { status: { in: ['started', 'in_progress'] } }
    }),
    refetchInterval: 30000, // Refresh every 30 seconds
  });

  // Today's task assignments
  const { data: todaysTasks } = useQuery({
    queryKey: ['tasks', 'today'],
    queryFn: () => getTodaysTasks({
      fields: [
        'id', 'assignmentType', 'status', 'estimatedDurationMinutes',
        {
          assignedInspector: ['firstName', 'lastName'],
          assignedSchool: ['name', 'address', 'qrCode']
        }
      ]
    }),
    refetchInterval: 60000, // Refresh every minute
  });

  return (
    <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
      {/* Live Inspections */}
      <div className="bg-white p-6 rounded-lg shadow">
        <h3 className="text-lg font-semibold mb-4">
          Active Inspections ({activeInspections?.data.length || 0})
        </h3>
        <div className="space-y-3">
          {activeInspections?.data.map(inspection => (
            <div key={inspection.id} className="flex items-center justify-between p-3 bg-blue-50 rounded">
              <div>
                <p className="font-medium">{inspection.school.name}</p>
                <p className="text-sm text-gray-600">
                  Inspector: {inspection.inspector.firstName} {inspection.inspector.lastName}
                </p>
              </div>
              <div className="text-right">
                <div className="flex items-center space-x-2">
                  <div className="w-16 bg-gray-200 rounded-full h-2">
                    <div 
                      className="bg-blue-600 h-2 rounded-full"
                      style={{ width: `${inspection.completionPercentage}%` }}
                    />
                  </div>
                  <span className="text-sm font-medium">
                    {inspection.completionPercentage}%
                  </span>
                </div>
                <p className="text-xs text-gray-500">
                  {inspection.defectsFound} defects found
                </p>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Today's Assignments */}
      <div className="bg-white p-6 rounded-lg shadow">
        <h3 className="text-lg font-semibold mb-4">
          Today's Assignments ({todaysTasks?.data.length || 0})
        </h3>
        <div className="space-y-3">
          {todaysTasks?.data.map(task => (
            <div key={task.id} className="p-3 border rounded">
              <div className="flex justify-between items-start">
                <div>
                  <p className="font-medium">{task.assignedSchool.name}</p>
                  <p className="text-sm text-gray-600">
                    {task.assignedInspector.firstName} {task.assignedInspector.lastName}
                  </p>
                  <p className="text-xs text-gray-500">
                    Est. {task.estimatedDurationMinutes} minutes
                  </p>
                </div>
                <span className={`px-2 py-1 text-xs rounded ${
                  task.status === 'completed' ? 'bg-green-100 text-green-800' :
                  task.status === 'in_progress' ? 'bg-blue-100 text-blue-800' :
                  'bg-gray-100 text-gray-800'
                }`}>
                  {task.status}
                </span>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
```

**4. Template Builder Interface:**
```typescript
// src/components/TemplateBuilder.tsx
import { useQuery, useMutation } from '@tanstack/react-query';
import { listLayoutTemplates, createLayoutTemplate, createRoute } from '../lib/ash_rpc';

export function TemplateBuilder() {
  const [isCreating, setIsCreating] = useState(false);
  const [templateData, setTemplateData] = useState({
    name: '',
    code: '',
    schoolType: 'male' as 'male' | 'female' | 'mixed',
    capacityStudents: 300,
    description: ''
  });

  // Fetch existing templates
  const { data: templates } = useQuery({
    queryKey: ['layout-templates'],
    queryFn: () => listLayoutTemplates({
      fields: ['id', 'name', 'code', 'schoolType', 'capacityStudents', 'description']
    })
  });

  // Create template mutation
  const createTemplateMutation = useMutation({
    mutationFn: (data: typeof templateData) => createLayoutTemplate({
      input: data,
      fields: ['id', 'name', 'code']
    }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['layout-templates'] });
      setIsCreating(false);
      setTemplateData({ name: '', code: '', schoolType: 'male', capacityStudents: 300, description: '' });
    }
  });

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <h2 className="text-2xl font-bold">Layout Templates</h2>
        <button 
          onClick={() => setIsCreating(true)}
          className="px-4 py-2 bg-green-600 text-white rounded hover:bg-green-700"
        >
          Create New Template
        </button>
      </div>

      {/* Create Template Form */}
      {isCreating && (
        <div className="bg-white p-6 rounded-lg shadow border">
          <h3 className="text-lg font-semibold mb-4">Create Layout Template</h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <input
              type="text"
              placeholder="Template Name"
              value={templateData.name}
              onChange={(e) => setTemplateData(prev => ({ ...prev, name: e.target.value }))}
              className="p-2 border rounded"
            />
            <input
              type="text"
              placeholder="Template Code (e.g., MKH_PRI_V2)"
              value={templateData.code}
              onChange={(e) => setTemplateData(prev => ({ ...prev, code: e.target.value }))}
              className="p-2 border rounded"
            />
            <select
              value={templateData.schoolType}
              onChange={(e) => setTemplateData(prev => ({ ...prev, schoolType: e.target.value as any }))}
              className="p-2 border rounded"
            >
              <option value="male">Male School</option>
              <option value="female">Female School</option>
              <option value="mixed">Mixed School</option>
            </select>
            <input
              type="number"
              placeholder="Student Capacity"
              value={templateData.capacityStudents}
              onChange={(e) => setTemplateData(prev => ({ ...prev, capacityStudents: parseInt(e.target.value) }))}
              className="p-2 border rounded"
            />
          </div>
          <textarea
            placeholder="Description"
            value={templateData.description}
            onChange={(e) => setTemplateData(prev => ({ ...prev, description: e.target.value }))}
            className="w-full p-2 border rounded mt-4"
            rows={3}
          />
          <div className="flex space-x-2 mt-4">
            <button
              onClick={() => createTemplateMutation.mutate(templateData)}
              disabled={createTemplateMutation.isPending}
              className="px-4 py-2 bg-blue-600 text-white rounded hover:bg-blue-700"
            >
              {createTemplateMutation.isPending ? 'Creating...' : 'Create Template'}
            </button>
            <button
              onClick={() => setIsCreating(false)}
              className="px-4 py-2 bg-gray-500 text-white rounded hover:bg-gray-600"
            >
              Cancel
            </button>
          </div>
        </div>
      )}

      {/* Templates Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {templates?.data.map(template => (
          <div key={template.id} className="bg-white p-6 rounded-lg shadow border">
            <div className="flex justify-between items-start mb-3">
              <h3 className="font-semibold text-lg">{template.name}</h3>
              <span className="bg-blue-100 text-blue-800 text-xs px-2 py-1 rounded">
                {template.code}
              </span>
            </div>
            <div className="space-y-2 text-sm text-gray-600">
              <p>Type: {template.schoolType}</p>
              <p>Capacity: {template.capacityStudents} students</p>
              <p>{template.description}</p>
            </div>
            <div className="flex space-x-2 mt-4">
              <button className="text-blue-600 hover:underline text-sm">
                Edit Template
              </button>
              <button className="text-green-600 hover:underline text-sm">
                Clone Template  
              </button>
              <button className="text-purple-600 hover:underline text-sm">
                Design Route
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
```

---

## 📱 Expo Mobile App Features

### 🔐 Agent Authentication Flow

**1. Device Registration Screen:**
```typescript
// src/screens/DeviceRegistrationScreen.tsx
import { useState } from 'react';
import { useMutation } from '@tanstack/react-query';
import * as Application from 'expo-application';
import * as LocalAuthentication from 'expo-local-authentication';
import { validateAgentCode, bindDevice } from '../lib/ash_rpc';

export function DeviceRegistrationScreen() {
  const [registrationCode, setRegistrationCode] = useState('');
  const [step, setStep] = useState<'code' | 'fingerprint' | 'success'>('code');

  // Validate 6-digit code
  const validateCodeMutation = useMutation({
    mutationFn: (code: string) => validateAgentCode({
      input: { code },
      fields: ['id', 'agentId', 'status']
    }),
    onSuccess: (result) => {
      if (result.success) {
        setStep('fingerprint');
      }
    }
  });

  // Bind device with fingerprint
  const bindDeviceMutation = useMutation({
    mutationFn: async (codeValidation: any) => {
      // Get device info
      const androidId = await Application.getAndroidId();
      const deviceModel = await Application.getDeviceNameAsync();
      
      // Request fingerprint
      const biometricResult = await LocalAuthentication.authenticateAsync({
        promptMessage: 'Register your fingerprint for FMMA app access',
        biometryType: LocalAuthentication.AuthenticationType.FINGERPRINT
      });

      if (!biometricResult.success) {
        throw new Error('Fingerprint registration failed');
      }

      // Bind device (fingerprint template will be hashed on backend)
      return bindDevice({
        input: {
          deviceId: androidId,
          deviceModel: deviceModel,
          fingerprintTemplate: 'fingerprint_data_hash', // In real app, use biometric data
          appVersion: '1.0.0'
        },
        fields: ['id', 'status', 'deviceBoundAt']
      });
    },
    onSuccess: () => {
      setStep('success');
    }
  });

  const handleCodeSubmit = () => {
    if (registrationCode.length === 6) {
      validateCodeMutation.mutate(registrationCode);
    }
  };

  const handleFingerprintSetup = () => {
    bindDeviceMutation.mutate(validateCodeMutation.data);
  };

  return (
    <div className="flex-1 justify-center items-center p-6">
      {step === 'code' && (
        <div className="w-full max-w-md">
          <h1 className="text-2xl font-bold text-center mb-8">Agent Registration</h1>
          
          <div className="space-y-4">
            <div>
              <label className="block text-sm font-medium mb-2">
                Enter 6-digit registration code:
              </label>
              <input
                value={registrationCode}
                onChangeText={setRegistrationCode}
                placeholder="123456"
                keyboardType="numeric"
                maxLength={6}
                className="w-full p-3 border rounded text-center text-lg tracking-wider"
              />
            </div>
            
            <button
              onPress={handleCodeSubmit}
              disabled={registrationCode.length !== 6 || validateCodeMutation.isPending}
              className="w-full p-3 bg-blue-600 text-white rounded font-medium"
            >
              {validateCodeMutation.isPending ? 'Validating...' : 'Validate Code'}
            </button>

            {validateCodeMutation.isError && (
              <p className="text-red-600 text-center">
                Invalid registration code. Please check with your supervisor.
              </p>
            )}
          </div>
        </div>
      )}

      {step === 'fingerprint' && (
        <div className="w-full max-w-md">
          <h1 className="text-2xl font-bold text-center mb-8">Setup Fingerprint</h1>
          
          <div className="text-center space-y-6">
            <div className="w-24 h-24 mx-auto bg-blue-100 rounded-full flex items-center justify-center">
              <span className="text-4xl">👆</span>
            </div>
            
            <p className="text-gray-600">
              Your device will be registered for FMMA inspections.
              Please register your fingerprint for secure access.
            </p>
            
            <button
              onPress={handleFingerprintSetup}
              disabled={bindDeviceMutation.isPending}
              className="w-full p-3 bg-green-600 text-white rounded font-medium"
            >
              {bindDeviceMutation.isPending ? 'Registering...' : 'Register Fingerprint'}
            </button>
          </div>
        </div>
      )}

      {step === 'success' && (
        <div className="w-full max-w-md text-center">
          <div className="w-24 h-24 mx-auto bg-green-100 rounded-full flex items-center justify-center mb-6">
            <span className="text-4xl">✅</span>
          </div>
          <h1 className="text-2xl font-bold mb-4">Registration Complete!</h1>
          <p className="text-gray-600 mb-6">
            Your device is now registered for FMMA inspections.
            You can now start performing school inspections.
          </p>
          <button
            onPress={() => {/* Navigate to main app */}}
            className="w-full p-3 bg-blue-600 text-white rounded font-medium"
          >
            Start Inspections
          </button>
        </div>
      )}
    </div>
  );
}
```

**2. QR Code Scanning & Location Validation:**
```typescript
// src/screens/SchoolCheckInScreen.tsx
import { useState, useEffect } from 'react';
import { useMutation, useQuery } from '@tanstack/react-query';
import { BarCodeScanner } from 'expo-barcode-scanner';
import * as Location from 'expo-location';
import { getSchoolByQr, validateLocation } from '../lib/ash_rpc';

export function SchoolCheckInScreen() {
  const [hasPermission, setHasPermission] = useState<boolean | null>(null);
  const [scanned, setScanned] = useState(false);
  const [schoolData, setSchoolData] = useState<any>(null);

  // Request camera permission
  useEffect(() => {
    const getBarCodeScannerPermissions = async () => {
      const { status } = await BarCodeScanner.requestPermissionsAsync();
      setHasPermission(status === 'granted');
    };
    getBarCodeScannerPermissions();
  }, []);

  // Get school data from QR code
  const getSchoolMutation = useMutation({
    mutationFn: (qrCode: string) => getSchoolByQr({
      fields: ['id', 'name', 'qrCode', 'latitude', 'longitude', 'gpsRadiusMeters'],
      filter: { qrCode: { eq: qrCode } }
    }),
    onSuccess: (result) => {
      if (result.success && result.data.length > 0) {
        setSchoolData(result.data[0]);
        validateLocationForSchool(result.data[0]);
      }
    }
  });

  // Validate agent location
  const validateLocationMutation = useMutation({
    mutationFn: async (school: any) => {
      // Get current location with high accuracy
      const location = await Location.getCurrentPositionAsync({
        accuracy: Location.Accuracy.High, // ±10 meters
      });

      // Client-side validation (faster than server call)
      const distance = calculateDistance(
        location.coords.latitude,
        location.coords.longitude,
        parseFloat(school.latitude),
        parseFloat(school.longitude)
      );

      const withinRange = distance <= (school.gpsRadiusMeters || 100);

      return {
        withinRange,
        distance: Math.round(distance),
        requiredRange: school.gpsRadiusMeters || 100,
        agentLocation: {
          latitude: location.coords.latitude,
          longitude: location.coords.longitude,
          accuracy: location.coords.accuracy
        }
      };
    }
  });

  const validateLocationForSchool = (school: any) => {
    validateLocationMutation.mutate(school);
  };

  const handleBarCodeScanned = ({ type, data }: any) => {
    setScanned(true);
    getSchoolMutation.mutate(data);
  };

  // Haversine distance calculation
  const calculateDistance = (lat1: number, lon1: number, lat2: number, lon2: number) => {
    const R = 6371000; // Earth radius in meters
    const dLat = (lat2 - lat1) * Math.PI / 180;
    const dLon = (lon2 - lon1) * Math.PI / 180;
    const a = Math.sin(dLat/2) * Math.sin(dLat/2) +
              Math.cos(lat1 * Math.PI / 180) * Math.cos(lat2 * Math.PI / 180) *
              Math.sin(dLon/2) * Math.sin(dLon/2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
    return R * c;
  };

  if (hasPermission === null) {
    return <div>Requesting camera permission...</div>;
  }
  if (hasPermission === false) {
    return <div>No access to camera</div>;
  }

  return (
    <div className="flex-1">
      {!scanned ? (
        <div className="flex-1">
          <BarCodeScanner
            onBarCodeScanned={scanned ? undefined : handleBarCodeScanned}
            style={{ flex: 1 }}
          />
          <div className="absolute bottom-0 left-0 right-0 bg-black bg-opacity-50 p-6">
            <p className="text-white text-center text-lg">
              Scan the QR code at the school gate
            </p>
          </div>
        </div>
      ) : (
        <div className="flex-1 justify-center items-center p-6">
          {getSchoolMutation.isPending && (
            <div className="text-center">
              <p className="text-lg">Validating QR code...</p>
            </div>
          )}

          {schoolData && (
            <div className="w-full max-w-md">
              <h2 className="text-2xl font-bold text-center mb-6">{schoolData.name}</h2>
              
              {validateLocationMutation.isPending && (
                <div className="text-center">
                  <p className="text-lg">Checking your location...</p>
                </div>
              )}

              {validateLocationMutation.data && (
                <div className="text-center space-y-4">
                  {validateLocationMutation.data.withinRange ? (
                    <div className="bg-green-100 p-4 rounded">
                      <p className="text-green-800 font-medium">✅ Location Verified</p>
                      <p className="text-sm text-green-600">
                        You are {validateLocationMutation.data.distance}m from the school
                      </p>
                      <button
                        onPress={() => {/* Navigate to inspection */}}
                        className="w-full mt-4 p-3 bg-green-600 text-white rounded font-medium"
                      >
                        Start Inspection
                      </button>
                    </div>
                  ) : (
                    <div className="bg-red-100 p-4 rounded">
                      <p className="text-red-800 font-medium">❌ Location Invalid</p>
                      <p className="text-sm text-red-600">
                        You are {validateLocationMutation.data.distance}m from the school.
                        Must be within {validateLocationMutation.data.requiredRange}m.
                      </p>
                      <button
                        onPress={() => setScanned(false)}
                        className="w-full mt-4 p-3 bg-blue-600 text-white rounded font-medium"
                      >
                        Try Again
                      </button>
                    </div>
                  )}
                </div>
              )}
            </div>
          )}

          {getSchoolMutation.isError && (
            <div className="text-center">
              <p className="text-red-600">Invalid QR code. Please try again.</p>
              <button
                onPress={() => setScanned(false)}
                className="mt-4 px-4 py-2 bg-blue-600 text-white rounded"
              >
                Scan Again
              </button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
```

**3. Inspection Workflow Screen:**
```typescript
// src/screens/InspectionScreen.tsx
import { useState } from 'react';
import { useQuery, useMutation } from '@tanstack/react-query';
import { listDefectCodes, createInspection, createDefectReport } from '../lib/ash_rpc';

export function InspectionScreen({ route }: any) {
  const { schoolId, taskAssignmentId } = route.params;
  const [currentStep, setCurrentStep] = useState(1);
  const [selectedDefectCode, setSelectedDefectCode] = useState<string>('');

  // Get defect codes for dropdown
  const { data: defectCodes } = useQuery({
    queryKey: ['defect-codes'],
    queryFn: () => listDefectCodes({
      fields: ['id', 'code', 'name', 'category', 'assetType', 'severityLevel']
    })
  });

  // Create inspection session
  const createInspectionMutation = useMutation({
    mutationFn: (inspectionData: any) => createInspection({
      input: {
        qrCodeScanned: inspectionData.qrCode,
        checkInLatitude: inspectionData.latitude,
        checkInLongitude: inspectionData.longitude,
        inspectionType: 'multi',
        taskAssignmentId: taskAssignmentId,
        inspectorId: inspectionData.inspectorId,
        schoolId: schoolId
      },
      fields: ['id', 'status', 'startedAt']
    })
  });

  // Report defect
  const reportDefectMutation = useMutation({
    mutationFn: (defectData: any) => createDefectReport({
      input: {
        locationDescription: defectData.locationDescription,
        defectCodeId: selectedDefectCode,
        urgencyLevel: defectData.urgencyLevel,
        inspectorRemarks: defectData.remarks,
        inspectionId: createInspectionMutation.data?.data.id,
        roomId: defectData.roomId,
        reportedById: defectData.inspectorId
      },
      fields: ['id', 'defectStatus', 'reportedAt']
    }),
    onSuccess: () => {
      // Move to next inspection step
      setCurrentStep(prev => prev + 1);
    }
  });

  return (
    <div className="flex-1 bg-gray-50">
      {/* Header */}
      <div className="bg-white p-4 shadow">
        <h1 className="text-lg font-semibold">School Inspection</h1>
        <p className="text-sm text-gray-600">Step {currentStep} of 15</p>
        <div className="w-full bg-gray-200 rounded-full h-2 mt-2">
          <div 
            className="bg-blue-600 h-2 rounded-full"
            style={{ width: `${(currentStep / 15) * 100}%` }}
          />
        </div>
      </div>

      {/* Current Step Content */}
      <div className="flex-1 p-4">
        <div className="bg-white rounded-lg p-4 mb-4">
          <h2 className="text-lg font-medium mb-2">Administration Building</h2>
          <p className="text-gray-600 mb-4">
            Check admin offices, reception area, and principal's room.
            Expected time: 10 minutes.
          </p>
          
          {/* Expected Assets Checklist */}
          <div className="space-y-2">
            <h3 className="font-medium">Expected Assets:</h3>
            {['Air Conditioner', 'Principal Desk', 'Computer System', 'Fire Extinguisher'].map((asset, index) => (
              <div key={index} className="flex items-center space-x-3">
                <input type="checkbox" className="w-4 h-4" />
                <span>{asset}</span>
              </div>
            ))}
          </div>
        </div>

        {/* Quick Actions */}
        <div className="space-y-3">
          <button className="w-full p-3 bg-green-600 text-white rounded font-medium">
            📸 Take Overview Photo
          </button>
          
          <button className="w-full p-3 bg-orange-600 text-white rounded font-medium">
            ⚠️ Report Defect
          </button>
          
          <button className="w-full p-3 bg-blue-600 text-white rounded font-medium">
            ✅ Complete Step
          </button>
        </div>

        {/* Defect Codes Quick Access */}
        <div className="mt-6 bg-white rounded-lg p-4">
          <h3 className="font-medium mb-3">Quick Defect Codes</h3>
          <div className="grid grid-cols-2 gap-2">
            {defectCodes?.data.slice(0, 4).map(code => (
              <button
                key={code.id}
                onPress={() => setSelectedDefectCode(code.id)}
                className="p-2 text-left border rounded text-xs"
              >
                <p className="font-medium">{code.code}</p>
                <p className="text-gray-600">{code.name}</p>
              </button>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
```

---

## 🔗 API Integration Examples

### 📡 RPC Function Usage Patterns

**1. Basic Data Fetching:**
```typescript
// Fetch with field selection (like GraphQL)
const { data: schools } = useQuery({
  queryKey: ['schools', 'detailed'],
  queryFn: () => listSchools({
    fields: [
      'id', 'name', 'qrCode', 'latitude', 'longitude',
      {
        group: ['name', 'code', {
          cluster: ['name', 'code', {
            province: ['name', 'code']
          }]
        }]
      }
    ]
  })
});
```

**2. Filtering and Searching:**
```typescript
// Search schools by province
const { data: makkahSchools } = useQuery({
  queryKey: ['schools', 'makkah'],
  queryFn: () => listSchools({
    fields: ['id', 'name', 'code'],
    filter: {
      group: {
        cluster: {
          province: { name: { eq: 'Makkah' } }
        }
      }
    }
  })
});
```

**3. Optimistic Updates:**
```typescript
// Create defect with optimistic update
const createDefectMutation = useMutation({
  mutationFn: (defectData: any) => createDefectReport({
    input: defectData,
    fields: ['id', 'defectStatus', 'reportedAt']
  }),
  onMutate: async (newDefect) => {
    // Cancel outgoing refetches
    await queryClient.cancelQueries({ queryKey: ['defects'] });
    
    // Snapshot previous value
    const previousDefects = queryClient.getQueryData(['defects']);
    
    // Optimistically update
    queryClient.setQueryData(['defects'], (old: any) => [...old, newDefect]);
    
    return { previousDefects };
  },
  onError: (err, newDefect, context) => {
    // Rollback on error
    queryClient.setQueryData(['defects'], context?.previousDefects);
  },
  onSettled: () => {
    // Refetch after mutation
    queryClient.invalidateQueries({ queryKey: ['defects'] });
  }
});
```

---

## 🎯 Recommended Architecture

### 📁 Project Structure

**React Web Dashboard:**
```
src/
  components/
    admin/
      OrganizationManager.tsx
      SchoolManager.tsx
      TemplateBuilder.tsx
      UserInviteSystem.tsx
    dashboard/
      InspectionDashboard.tsx
      AnalyticsDashboard.tsx
      LiveMonitoring.tsx
    common/
      Navbar.tsx
      LoadingSpinner.tsx
  hooks/
    useAuth.ts
    useRealTimeUpdates.ts
  lib/
    ash_rpc.ts          # Generated types
    queryClient.ts      # TanStack config
    api.ts             # API helpers
  pages/
    Dashboard.tsx
    Schools.tsx
    Templates.tsx
    Analytics.tsx
```

**Expo Mobile App:**
```
src/
  screens/
    auth/
      DeviceRegistrationScreen.tsx
      LoginScreen.tsx
    inspection/
      SchoolCheckInScreen.tsx
      InspectionScreen.tsx
      DefectReportScreen.tsx
      PhotoCaptureScreen.tsx
    tasks/
      TodaysTasksScreen.tsx
      TaskDetailScreen.tsx
  components/
    QRScanner.tsx
    LocationValidator.tsx
    DefectCodePicker.tsx
    ProgressTracker.tsx
  hooks/
    useLocation.ts
    useBiometrics.ts
    useOfflineSync.ts
  lib/
    ash_rpc.ts          # Same generated types
    queryClient.ts      # TanStack config
    storage.ts         # Offline storage
```

---

## 🔄 Real-time Features

### 📡 Live Updates with TanStack Query

**1. Polling for Real-time Data:**
```typescript
// Real-time inspection monitoring
const { data: liveInspections } = useQuery({
  queryKey: ['inspections', 'live'],
  queryFn: () => listInspections({
    fields: ['id', 'status', 'completionPercentage', 'defectsFound']
  }),
  refetchInterval: 15000, // Update every 15 seconds
  refetchIntervalInBackground: true,
});
```

**2. WebSocket Integration (Future):**
```typescript
// When real-time subscriptions are added
useEffect(() => {
  const ws = new WebSocket('ws://localhost:4000/socket');
  ws.onmessage = (event) => {
    const update = JSON.parse(event.data);
    queryClient.setQueryData(['inspections', update.inspectionId], update);
  };
  return () => ws.close();
}, []);
```

---

## 📱 Mobile-Specific Features

### 🔍 Offline Support with TanStack Query

**1. Offline Query Persistence:**
```typescript
import { persistQueryClient } from '@tanstack/react-query-persist-client-core';
import AsyncStorage from '@react-native-async-storage/async-storage';

// Persist queries for offline access
persistQueryClient({
  queryClient,
  persister: {
    persistClient: async (client) => {
      await AsyncStorage.setItem('query-cache', JSON.stringify(client));
    },
    restoreClient: async () => {
      const stored = await AsyncStorage.getItem('query-cache');
      return stored ? JSON.parse(stored) : undefined;
    },
    removeClient: async () => {
      await AsyncStorage.removeItem('query-cache');
    }
  }
});
```

**2. Background Sync:**
```typescript
// Queue mutations for offline sync
const createDefectOfflineMutation = useMutation({
  mutationFn: async (defectData) => {
    if (isOnline) {
      return createDefectReport({ input: defectData, fields: ['id'] });
    } else {
      // Store in local queue
      await AsyncStorage.setItem(
        `offline-defect-${Date.now()}`, 
        JSON.stringify(defectData)
      );
      return { success: true, offline: true };
    }
  }
});
```

---

## 🎨 UI Component Examples

### 📊 Dashboard Cards with Live Data

**1. KPI Cards:**
```typescript
// src/components/KPICard.tsx
interface KPICardProps {
  title: string;
  value: number;
  unit?: string;
  trend?: 'up' | 'down' | 'neutral';
  loading?: boolean;
}

export function KPICard({ title, value, unit, trend, loading }: KPICardProps) {
  return (
    <div className="bg-white p-6 rounded-lg shadow">
      <h3 className="text-sm font-medium text-gray-600">{title}</h3>
      {loading ? (
        <div className="animate-pulse">
          <div className="h-8 bg-gray-200 rounded mt-2"></div>
        </div>
      ) : (
        <div className="flex items-baseline mt-2">
          <span className="text-3xl font-bold text-gray-900">{value}</span>
          {unit && <span className="ml-1 text-sm text-gray-600">{unit}</span>}
          {trend && (
            <span className={`ml-2 text-sm ${
              trend === 'up' ? 'text-green-600' : 
              trend === 'down' ? 'text-red-600' : 
              'text-gray-600'
            }`}>
              {trend === 'up' ? '↗' : trend === 'down' ? '↘' : '→'}
            </span>
          )}
        </div>
      )}
    </div>
  );
}

// Usage in Dashboard
function AnalyticsDashboard() {
  const { data: inspectionStats, isLoading } = useQuery({
    queryKey: ['inspection-stats', 'today'],
    queryFn: () => listInspections({
      fields: ['id', 'status', 'defectsFound'],
      filter: { 
        startedAt: { 
          greaterThan: new Date().toISOString().split('T')[0] 
        }
      }
    }),
    refetchInterval: 30000,
  });

  const completionRate = inspectionStats?.data 
    ? (inspectionStats.data.filter(i => i.status === 'completed').length / inspectionStats.data.length) * 100 
    : 0;

  return (
    <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
      <KPICard 
        title="Today's Inspections" 
        value={inspectionStats?.data.length || 0}
        loading={isLoading}
      />
      <KPICard 
        title="Completion Rate" 
        value={Math.round(completionRate)}
        unit="%"
        trend={completionRate > 85 ? 'up' : 'down'}
        loading={isLoading}
      />
      <KPICard 
        title="Defects Found" 
        value={inspectionStats?.data.reduce((sum, i) => sum + i.defectsFound, 0) || 0}
        loading={isLoading}
      />
      <KPICard 
        title="Active Agents" 
        value={new Set(inspectionStats?.data.map(i => i.inspectorId)).size || 0}
        loading={isLoading}
      />
    </div>
  );
}
```

---

## ⚡ Performance Optimizations

### 🚀 TanStack Query Best Practices

**1. Query Key Management:**
```typescript
// src/lib/queryKeys.ts
export const queryKeys = {
  schools: {
    all: ['schools'] as const,
    lists: () => [...queryKeys.schools.all, 'list'] as const,
    list: (filters: any) => [...queryKeys.schools.lists(), filters] as const,
    details: () => [...queryKeys.schools.all, 'detail'] as const,
    detail: (id: string) => [...queryKeys.schools.details(), id] as const,
  },
  inspections: {
    all: ['inspections'] as const,
    lists: () => [...queryKeys.inspections.all, 'list'] as const,
    byStatus: (status: string) => [...queryKeys.inspections.lists(), status] as const,
  },
} as const;

// Usage
const { data } = useQuery({
  queryKey: queryKeys.schools.detail(schoolId),
  queryFn: () => getSchool({ /* ... */ })
});
```

**2. Data Transformation with `select`:**
```typescript
// Transform data to prevent unnecessary re-renders
const { data: schoolNames } = useQuery({
  queryKey: ['schools'],
  queryFn: () => listSchools({
    fields: ['id', 'name', 'code']
  }),
  select: (data) => data.data.map(school => ({
    value: school.id,
    label: `${school.name} (${school.code})`
  }))
});
```

**3. Prefetching for Better UX:**
```typescript
// Prefetch related data
const prefetchSchoolDetails = (schoolId: string) => {
  queryClient.prefetchQuery({
    queryKey: queryKeys.schools.detail(schoolId),
    queryFn: () => listSchools({
      fields: ['id', 'name', 'qrCode', 'latitude', 'longitude', {
        buildings: ['id', 'name', {
          zones: ['id', 'name', {
            rooms: ['id', 'name', {
              assets: ['id', 'name', 'assetType']
            }]
          }]
        }]
      }],
      filter: { id: { eq: schoolId } }
    })
  });
};
```

---

## 🎯 Next Steps

### 🔨 Implementation Priority

**Week 1: React Web Dashboard**
1. ✅ Setup TanStack Query
2. ✅ Build Organization Manager
3. ✅ Create School Manager with QR generation
4. ✅ Build Template Builder interface

**Week 2: Expo Mobile App**
1. ✅ Setup project with required packages
2. ✅ Implement device registration flow
3. ✅ Build QR scanning + GPS validation
4. ✅ Create inspection workflow screens

**Week 3: Advanced Features**
1. ✅ Real-time dashboard updates
2. ✅ Offline support for mobile
3. ✅ Photo capture and upload
4. ✅ Template-guided inspection routes

### 📚 Additional Resources

- **TanStack Query Docs**: https://tanstack.com/query/latest
- **Expo Documentation**: https://docs.expo.dev/
- **FMMA Backend API**: `http://localhost:4000/rpc/run`
- **Generated Types**: `/assets/js/ash_rpc.ts`

---

## 🔄 Development Workflow

1. **Copy Types**: Always copy latest `ash_rpc.ts` after backend changes
2. **Type Safety**: Use generated types for all API calls
3. **Error Handling**: RPC returns `{success, data/errors}` structure
4. **Testing**: Use TanStack Query devtools for debugging
5. **Performance**: Leverage field selection for efficient data loading

The FMMA backend provides **perfect TypeScript integration** with TanStack Query - you get full autocomplete, type checking, and optimal data fetching patterns!

🚀 **Ready to build government-scale facility management applications!**