'use client';

import { useCallback, useState } from 'react';
import { useDropzone } from 'react-dropzone';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { UPLOAD_LIMITS } from '@/lib/policies';
import { formatFileSize } from '@/lib/format';

interface FileUploaderProps {
  onFileSelect: (file: File) => void;
  onFileRemove: () => void;
  selectedFile?: File | null;
  accept?: Record<string, string[]>;
  maxSize?: number;
  className?: string;
}

export function FileUploader({
  onFileSelect,
  onFileRemove,
  selectedFile,
  accept = {
    'image/*': ['.jpeg', '.jpg', '.png'],
    'application/pdf': ['.pdf'],
  },
  maxSize = UPLOAD_LIMITS.MAX_FILE_SIZE,
  className,
}: FileUploaderProps) {
  const [error, setError] = useState<string | null>(null);

  const onDrop = useCallback(
    (acceptedFiles: File[], rejectedFiles: unknown[]) => {
      setError(null);

      if (rejectedFiles.length > 0) {
        const rejection = rejectedFiles[0] as {
          errors: Array<{ code: string }>;
        };
        if (rejection.errors[0]?.code === 'file-too-large') {
          setError(`File size must be less than ${formatFileSize(maxSize)}`);
        } else if (rejection.errors[0]?.code === 'file-invalid-type') {
          setError(
            'File type not supported. Please upload JPG, PNG, or PDF files.'
          );
        } else {
          setError('File upload failed. Please try again.');
        }
        return;
      }

      if (acceptedFiles.length > 0) {
        onFileSelect(acceptedFiles[0]!);
      }
    },
    [onFileSelect, maxSize]
  );

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept,
    maxSize,
    multiple: false,
  });

  const handleRemove = () => {
    setError(null);
    onFileRemove();
  };

  return (
    <div className={className}>
      {selectedFile ? (
        <Card className="p-4">
          <div className="flex items-center justify-between">
            <div className="flex-1">
              <p className="font-medium">{selectedFile.name}</p>
              <p className="text-sm text-muted-foreground">
                {formatFileSize(selectedFile.size)}
              </p>
            </div>
            <Button variant="outline" size="sm" onClick={handleRemove}>
              Remove
            </Button>
          </div>
        </Card>
      ) : (
        <Card
          {...getRootProps()}
          className={`p-8 text-center cursor-pointer transition-colors ${
            isDragActive
              ? 'border-primary bg-primary/5'
              : 'border-dashed hover:border-primary/50'
          }`}
        >
          <input {...getInputProps()} />
          <div className="space-y-2">
            <p className="text-lg font-medium">
              {isDragActive ? 'Drop file here' : 'Upload proof of purchase'}
            </p>
            <p className="text-sm text-muted-foreground">
              Drag & drop or click to select
            </p>
            <p className="text-xs text-muted-foreground">
              JPG, PNG, or PDF up to {formatFileSize(maxSize)}
            </p>
          </div>
        </Card>
      )}
      {error && <p className="mt-2 text-sm text-destructive">{error}</p>}
    </div>
  );
}
