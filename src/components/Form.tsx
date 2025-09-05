'use client';

import { ReactNode } from 'react';
import { useForm, UseFormReturn } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Form as FormPrimitive } from '@/components/ui/form';

interface FormProps<T extends z.ZodType> {
  schema: T;
  onSubmit: (data: z.infer<T>) => void | Promise<void>;
  children: (form: UseFormReturn<z.infer<T>>) => ReactNode;
  defaultValues?: Partial<z.infer<T>>;
  className?: string;
}

export function Form<T extends z.ZodType>({
  schema,
  onSubmit,
  children,
  defaultValues,
  className,
}: FormProps<T>) {
  const form = useForm<z.infer<T>>({
    resolver: zodResolver(schema),
    defaultValues: defaultValues as z.infer<T>,
  });

  const handleSubmit = form.handleSubmit(async (data) => {
    try {
      await onSubmit(data);
    } catch (error) {
      console.error('Form submission error:', error);
    }
  });

  return (
    <FormPrimitive {...form}>
      <form onSubmit={handleSubmit} className={className}>
        {children(form)}
      </form>
    </FormPrimitive>
  );
}
