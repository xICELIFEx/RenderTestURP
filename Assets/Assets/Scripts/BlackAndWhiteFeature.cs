using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace Assets.Scripts
{
    public class BlackAndWhiteFeature : ScriptableRendererFeature
    {
        [System.Serializable]
        public class Settings
        {
            public Shader bwShader;
            [Range(0.0f, 1.0f)] public float intensity = 1.0f; 
            public RenderPassEvent renderPassEvent = RenderPassEvent.AfterRenderingPostProcessing;
        }

        private class BlackAndWhitePass : ScriptableRenderPass
        {
            private Material material;
            private RTHandle temporaryColorTexture;
            private Settings settings;

            public BlackAndWhitePass(Settings settings)
            {
                this.settings = settings;
                material = CoreUtils.CreateEngineMaterial(settings.bwShader);
            }

            public override void OnCameraSetup(CommandBuffer cmd, ref RenderingData renderingData)
            {
                RenderTextureDescriptor desc = renderingData.cameraData.cameraTargetDescriptor;
                desc.depthBufferBits = 0;
                RenderingUtils.ReAllocateIfNeeded(ref temporaryColorTexture, desc, FilterMode.Bilinear, TextureWrapMode.Clamp, name: "temporaryColorTexture");
                base.OnCameraSetup(cmd, ref renderingData);
            }

            public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
            {
                if (material == null)
                {
                    return;
                }
                
                material.SetFloat("_Intensity", settings.intensity);
                
                CommandBuffer cmd = CommandBufferPool.Get("BlackAndWhitePass");
                RTHandle cameraTarget = renderingData.cameraData.renderer.cameraColorTargetHandle;
                if (cameraTarget == null || cameraTarget.rt == null)
                {
                    Debug.LogError(1);
                    return;
                }
                
                CoreUtils.SetRenderTarget(cmd, temporaryColorTexture);
                Blitter.BlitTexture(cmd, cameraTarget, new Vector4(1,1,0,0), material, 0);
                CoreUtils.SetRenderTarget(cmd, cameraTarget);
                Blitter.BlitTexture(cmd, temporaryColorTexture, new Vector4(1,1,0,0), 0, false);
                
                context.ExecuteCommandBuffer(cmd);
                CommandBufferPool.Release(cmd);
            }

            public void Cleanup()
            {
                temporaryColorTexture?.Release();
                if (material != null)
                {
                    CoreUtils.Destroy(material);
                }
            }
        }
        
        public Settings settings = new Settings();
        private BlackAndWhitePass renderPass;
        
        public override void Create()
        {
            renderPass = new BlackAndWhitePass(settings);
            renderPass.renderPassEvent = settings.renderPassEvent;
        }

        public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
        {
            if (renderingData.cameraData.isSceneViewCamera)
            {
                return;
            }
            
            renderer.EnqueuePass(renderPass);
        }

        protected override void Dispose(bool disposing)
        {
            renderPass?.Cleanup();
            base.Dispose(disposing);
        }
    }
}